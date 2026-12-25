-module(nova_admin_code_controller).
-moduledoc "Controller that serves the source file of a loaded module.".
-export([
         get_code/1
        ]).

-doc """
`GET /code/:module`. Returns the source file of the loaded module named by
the `module` binding as
`{status, 200, #{~"content-type" => ~"text/plain; charset=utf-8"}, Source}`.

Returns `{status, 404}` when no atom with that name exists (no atom is
created), when the module is not loaded, when it has no recorded source, or
when the source file cannot be read.
""".
-spec get_code(Req :: map()) -> {status, 404} | {status, 200, map(), binary()}.
get_code(#{bindings := #{~"module" := ModuleBin}}) ->
    case loaded_module(ModuleBin) of
        {ok, Module} -> source(Module);
        error -> {status, 404}
    end.

loaded_module(Name) ->
    try binary_to_existing_atom(Name) of
        Module ->
            case code:is_loaded(Module) of
                {file, _} -> {ok, Module};
                false -> error
            end
    catch
        error:badarg -> error
    end.

source(Module) ->
    case proplists:get_value(source, Module:module_info(compile)) of
        undefined ->
            {status, 404};
        File ->
            case file:read_file(File) of
                {ok, Source} -> {status, 200, #{~"content-type" => ~"text/plain; charset=utf-8"}, Source};
                {error, _} -> {status, 404}
            end
    end.
