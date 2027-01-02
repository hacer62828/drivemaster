#ifndef DRIVEMASTER_CRASH_ENGINE_GDEXTENSION_H
#define DRIVEMASTER_CRASH_ENGINE_GDEXTENSION_H

#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/packed_byte_array.hpp>
#include <godot_cpp/variant/vector3.hpp>

namespace godot {

class DriveMasterCrashEngine : public RefCounted {
    GDCLASS(DriveMasterCrashEngine, RefCounted);

protected:
    static void _bind_methods();

public:
    DriveMasterCrashEngine() = default;

    int64_t abi_version() const;
    int64_t kernel_version() const;

    Dictionary auto_rig_f32(PackedByteArray vertices, int64_t vertex_count) const;
    Dictionary attach_parts_f32(
        PackedByteArray nodes,
        int64_t base_node_count,
        PackedByteArray beams,
        int64_t base_beam_count,
        PackedByteArray part_centers,
        PackedByteArray part_profiles
    ) const;

    Dictionary fit_wheel_hubs_f32(
        PackedByteArray nodes,
        PackedByteArray beams,
        PackedByteArray wheel_centers
    ) const;

    Dictionary step_world_f32(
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
    ) const;
};

} // namespace godot

#endif
