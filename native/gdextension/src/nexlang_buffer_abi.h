#ifndef DRIVEMASTER_NEXLANG_BUFFER_ABI_H
#define DRIVEMASTER_NEXLANG_BUFFER_ABI_H

#include <cstdint>

extern "C" {
struct nexlang_buffer {
    void *data;
    std::uint64_t byte_length;
};

std::int64_t dme_kernel_abi_version();
std::int64_t dme_kernel_version();
std::int64_t dme_auto_rig_f32(
    nexlang_buffer *vertices, std::int64_t vertex_count,
    nexlang_buffer *nodes, nexlang_buffer *beams,
    nexlang_buffer *vertex_map, nexlang_buffer *summary);
std::int64_t dme_attach_parts_f32(
    nexlang_buffer *nodes, std::int64_t base_node_count,
    nexlang_buffer *beams, std::int64_t base_beam_count,
    nexlang_buffer *part_centers, nexlang_buffer *part_profiles,
    std::int64_t part_count, nexlang_buffer *summary);
std::int64_t dme_fit_wheel_hubs_f32(
    nexlang_buffer *nodes, nexlang_buffer *beams, nexlang_buffer *wheel_centers);
std::int64_t dme_step_world_f32(
    nexlang_buffer *nodes, nexlang_buffer *velocities, std::int64_t node_count,
    nexlang_buffer *beams, std::int64_t beam_count,
    nexlang_buffer *contacts, std::int64_t contact_count,
    double delta_seconds, std::int64_t iterations,
    double gravity_x, double gravity_y, double gravity_z);
std::int64_t dme_reconcile_velocity_f32(
    nexlang_buffer *previous_nodes, nexlang_buffer *nodes,
    nexlang_buffer *velocities, std::int64_t node_count,
    double delta_seconds, double damping);
}

#endif
