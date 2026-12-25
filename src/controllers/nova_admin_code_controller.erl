-module(nova_admin_code_controller).
-moduledoc "Controller that serves the source file of a loaded module.".
-export([
         get_code/1
        ]).

-doc """
`GET /code/:module`. Looks up the `source` entry in the compile info of the
module named by the `module` binding and returns the file's contents as
`{status, 200, #{"content-type" => "text/html"}, Source}`, or `{status, 404}`
when the module has no recorded source.

The binding is converted with `binary_to_atom/1`, so every distinct name
creates an atom. The request crashes, and Nova answers with a 500, when the
module cannot be loaded or the source file cannot be read.
""".
-spec get_code(Req :: map()) -> {status, 404} | {status, 200, map(), binary()}.
get_code(Req = #{bindings := #{<<"module">> := ModuleBin}}) ->
    Module = binary_to_atom(ModuleBin),
    CompileInfo = Module:module_info(compile),
    case proplists:get_value(source, CompileInfo) of
        undefined ->
            {status, 404};
        SourceFile ->
            {ok, Source} = file:read_file(SourceFile),
            {status, 200, #{"content-type" => "text/html"}, Source}
    end.
