load("@rules_cc//cc/common:cc_info.bzl", "CcInfo")

def _impl(ctx):
    archives = []
    paths = {}
    flags = []
    for linker in ctx.attr.library[CcInfo].linking_context.linker_inputs.to_list():
        flags.extend(linker.user_link_flags)
        for library in linker.libraries:
            archive = library.static_library or library.pic_static_library
            if archive and archive.path not in paths:
                paths[archive.path] = True
                archives.append(archive)
    if not archives:
        fail("No static libraries available for Mozc")
    manifest = ctx.actions.declare_file(ctx.label.name + ".json")
    ctx.actions.write(manifest, json.encode({
        "archives": [a.path for a in archives],
        "link_flags": flags,
    }))
    return [DefaultInfo(files = depset([manifest] + archives))]

aikana_static_inputs = rule(
    implementation = _impl,
    attrs = {"library": attr.label(mandatory = True, providers = [CcInfo])},
)
