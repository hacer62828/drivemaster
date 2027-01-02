#include "crash_engine_extension.h"
#include "nexlang_buffer_abi.h"

#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/utility_functions.hpp>

#include <cstdint>
#include <cmath>
#include <limits>

using namespace godot;

namespace {
constexpr int64_t ABI_VERSION = 1;
constexpr int64_t NODE_STRIDE = 16;
constexpr int64_t VELOCITY_STRIDE = 12;
constexpr int64_t BEAM_STRIDE = 40;
constexpr int64_t CONTACT_STRIDE = 44;
constexpr int64_t NODE_CAPACITY = 67;
constexpr int64_t BEAM_CAPACITY = 192;

bool has_bytes(const PackedByteArray &array, int64_t required) {
    return required >= 0 && static_cast<int64_t>(array.size()) >= required;
}

nexlang_buffer borrowed_buffer(PackedByteArray &array) {
    return {array.is_empty() ? nullptr : static_cast<void *>(array.ptrw()),
            static_cast<uint64_t>(array.size())};
}

nexlang_buffer readonly_buffer(const PackedByteArray &array) {
    return {array.is_empty() ? nullptr : const_cast<uint8_t *>(array.ptr()),
            static_cast<uint64_t>(array.size())};
}
}

void DriveMasterCrashEngine::_bind_methods() {
    ClassDB::bind_method(D_METHOD("abi_version"), &DriveMasterCrashEngine::abi_version);
    ClassDB::bind_method(D_METHOD("kernel_version"), &DriveMasterCrashEngine::kernel_version);
    ClassDB::bind_method(D_METHOD("auto_rig_f32", "vertices", "vertex_count"),
                         &DriveMasterCrashEngine::auto_rig_f32);
    ClassDB::bind_method(
        D_METHOD("attach_parts_f32", "nodes", "base_node_count", "beams",
                 "base_beam_count", "part_centers", "part_profiles"),
        &DriveMasterCrashEngine::attach_parts_f32
    );
    ClassDB::bind_method(
        D_METHOD("fit_wheel_hubs_f32", "nodes", "beams", "wheel_centers"),
        &DriveMasterCrashEngine::fit_wheel_hubs_f32
    );
    ClassDB::bind_method(
        D_METHOD("step_world_f32", "nodes", "velocities", "node_count", "beams",
                 "beam_count", "contacts", "contact_count", "delta_seconds",
                 "iterations", "gravity"),
        &DriveMasterCrashEngine::step_world_f32
    );
}

int64_t DriveMasterCrashEngine::abi_version() const {
    return dme_kernel_abi_version();
}

int64_t DriveMasterCrashEngine::kernel_version() const {
    return dme_kernel_version();
}

Dictionary DriveMasterCrashEngine::auto_rig_f32(PackedByteArray vertices, int64_t vertex_count) const {
    Dictionary result;
    result["status"] = int64_t(-1);
    if (vertex_count < 4 || vertex_count > 100000 ||
        !has_bytes(vertices, vertex_count * 12)) {
        result["error"] = "Vertex count or source buffer length is invalid.";
        return result;
    }

    PackedByteArray nodes;
    PackedByteArray beams;
    PackedByteArray vertex_map;
    PackedByteArray summary;
    nodes.resize(static_cast<int64_t>(NODE_CAPACITY * NODE_STRIDE));
    beams.resize(static_cast<int64_t>(BEAM_CAPACITY * BEAM_STRIDE));
    vertex_map.resize(static_cast<int64_t>(vertex_count * 32));
    summary.resize(8);

    nexlang_buffer input_span = readonly_buffer(vertices);
    nexlang_buffer node_span = borrowed_buffer(nodes);
    nexlang_buffer beam_span = borrowed_buffer(beams);
    nexlang_buffer map_span = borrowed_buffer(vertex_map);
    nexlang_buffer summary_span = borrowed_buffer(summary);

    const int64_t status = dme_auto_rig_f32(
        &input_span, vertex_count, &node_span, &beam_span, &map_span, &summary_span
    );
    result["status"] = status;
    if (status != 0) {
        result["error"] = "NexLang auto-rig rejected the supplied geometry.";
        return result;
    }

    result["nodes"] = nodes;
    result["beams"] = beams;
    result["vertex_map"] = vertex_map;
    result["summary"] = summary;
    result["node_count"] = static_cast<int64_t>(summary.decode_u32(0));
    result["beam_count"] = static_cast<int64_t>(summary.decode_u32(4));
    return result;
}


Dictionary DriveMasterCrashEngine::attach_parts_f32(
    PackedByteArray nodes,
    int64_t base_node_count,
    PackedByteArray beams,
    int64_t base_beam_count,
    PackedByteArray part_centers,
    PackedByteArray part_profiles
) const {
    Dictionary result;
    result["status"] = int64_t(-1);
    if (base_node_count < 4 || base_node_count > 100000 ||
        base_beam_count < 0 || base_beam_count > 200000 ||
        part_centers.size() % 12 != 0 || part_profiles.size() % 20 != 0 ||
        part_centers.size() / 12 != part_profiles.size() / 20) {
        result["error"] = "Part attachment counts or input buffer lengths are invalid.";
        return result;
    }
    const int64_t part_count = static_cast<int64_t>(part_centers.size() / 12);
    if (part_count > 2000 ||
        !has_bytes(nodes, base_node_count * NODE_STRIDE) ||
        !has_bytes(beams, base_beam_count * BEAM_STRIDE)) {
        result["error"] = "The base structure buffers are too small or the part count is too large.";
        return result;
    }

    nodes.resize((base_node_count + part_count) * NODE_STRIDE);
    beams.resize((base_beam_count + part_count) * BEAM_STRIDE);
    PackedByteArray summary;
    summary.resize(8);

    nexlang_buffer node_span = borrowed_buffer(nodes);
    nexlang_buffer beam_span = borrowed_buffer(beams);
    nexlang_buffer center_span = readonly_buffer(part_centers);
    nexlang_buffer profile_span = readonly_buffer(part_profiles);
    nexlang_buffer summary_span = borrowed_buffer(summary);

    const int64_t status = dme_attach_parts_f32(
        &node_span, base_node_count, &beam_span, base_beam_count,
        &center_span, &profile_span, part_count, &summary_span
    );
    result["status"] = status;
    if (status < 0) {
        result["error"] = "NexLang rejected the part attachment descriptors or capacities.";
        return result;
    }

    result["nodes"] = nodes;
    result["beams"] = beams;
    result["summary"] = summary;
    result["node_count"] = static_cast<int64_t>(summary.decode_u32(0));
    result["beam_count"] = static_cast<int64_t>(summary.decode_u32(4));
    result["part_count"] = part_count;
    return result;
}



Dictionary DriveMasterCrashEngine::fit_wheel_hubs_f32(
    PackedByteArray nodes,
    PackedByteArray beams,
    PackedByteArray wheel_centers
) const {
    Dictionary result;
    result["status"] = int64_t(-1);
    if (!has_bytes(nodes, NODE_CAPACITY * NODE_STRIDE) ||
        !has_bytes(beams, BEAM_CAPACITY * BEAM_STRIDE) ||
        wheel_centers.size() != 4 * 12) {
        result["error"] = "Wheel fitting requires 67 nodes, 192 beams and exactly four wheel centers.";
        return result;
    }

    for (int64_t index = 0; index < 12; ++index) {
        const float value = wheel_centers.decode_float(static_cast<int32_t>(index * 4));
        if (!std::isfinite(value) || std::abs(value) > 10000.0f) {
            result["error"] = "Wheel center coordinates must be finite and within the supported model range.";
            return result;
        }
    }

    nexlang_buffer node_span = borrowed_buffer(nodes);
    nexlang_buffer beam_span = borrowed_buffer(beams);
    nexlang_buffer center_span = readonly_buffer(wheel_centers);
    const int64_t status = dme_fit_wheel_hubs_f32(
        &node_span, &beam_span, &center_span
    );
    result["status"] = status;
    if (status < 0) {
        result["error"] = "NexLang rejected the detected wheel geometry.";
        return result;
    }
    result["nodes"] = nodes;
    result["beams"] = beams;
    result["wheel_count"] = status;
    return result;
}

Dictionary DriveMasterCrashEngine::step_world_f32(
    PackedByteArray nodes,
    PackedByteArray velocities,
    int64_t node_count,
    PackedByteArray beams,
    int64_t beam_count,
    PackedByteArray contacts,
    int64_t contact_count,
    double delta_seconds,
    int64_t iterations,
    Vector3 gravity
) const {
    Dictionary result;
    result["status"] = int64_t(-1);

    if (node_count < 0 || node_count > 100000 || beam_count < 0 ||
        beam_count > 200000 || contact_count < 0 || contact_count > 256) {
        result["error"] = "A count is outside the engine's supported range.";
        return result;
    }
    if (!has_bytes(nodes, node_count * NODE_STRIDE) ||
        !has_bytes(velocities, node_count * VELOCITY_STRIDE) ||
        !has_bytes(beams, beam_count * BEAM_STRIDE) ||
        !has_bytes(contacts, contact_count * CONTACT_STRIDE)) {
        result["error"] = "A packed array is smaller than its declared record count.";
        return result;
    }

    PackedByteArray previous_nodes = nodes.duplicate();
    nexlang_buffer node_span = borrowed_buffer(nodes);
    nexlang_buffer velocity_span = borrowed_buffer(velocities);
    nexlang_buffer beam_span = borrowed_buffer(beams);
    nexlang_buffer contact_span = readonly_buffer(contacts);

    const int64_t status = dme_step_world_f32(
        &node_span, &velocity_span, node_count,
        &beam_span, beam_count,
        &contact_span, contact_count,
        delta_seconds, iterations,
        gravity.x, gravity.y, gravity.z
    );
    result["status"] = status;
    if (status < 0) {
        result["error"] = "NexLang world step rejected the supplied state.";
        return result;
    }

    nexlang_buffer previous_span = readonly_buffer(previous_nodes);
    nexlang_buffer solved_node_span = readonly_buffer(nodes);
    nexlang_buffer solved_velocity_span = borrowed_buffer(velocities);
    const int64_t velocity_status = dme_reconcile_velocity_f32(
        &previous_span, &solved_node_span, &solved_velocity_span,
        node_count, delta_seconds, 0.985
    );
    if (velocity_status < 0) {
        result["status"] = velocity_status;
        result["error"] = "NexLang velocity reconciliation rejected the solver output.";
        return result;
    }

    result["nodes"] = nodes;
    result["velocities"] = velocities;
    result["beams"] = beams;
    return result;
}
