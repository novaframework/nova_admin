-module(nova_admin_code_controller_tests).

-include_lib("eunit/include/eunit.hrl").

loaded_test() ->
    {status, 200, Headers, Source} = code(atom_to_binary(?MODULE)),
    ?assertEqual(~"text/plain; charset=utf-8", maps:get(~"content-type", Headers)),
    ?assertMatch({_, _}, binary:match(Source, ~"-module(nova_admin_code_controller_tests).")).

unknown_test() ->
    Name = iolist_to_binary([~"nova_admin_no_such_module_", integer_to_binary(erlang:unique_integer([positive]))]),
    ?assertEqual({status, 404}, code(Name)),
    ?assertError(badarg, binary_to_existing_atom(Name)).

not_loaded_test() ->
    ?assertEqual({status, 404}, code(~"ok")).

missing_source_test() ->
    Dir = filename:join(filename:basedir(user_cache, "nova_admin_tests"), integer_to_list(erlang:unique_integer([positive]))),
    File = filename:join(Dir, "nova_admin_gone.erl"),
    ok = filelib:ensure_dir(File),
    ok = file:write_file(File, ~"-module(nova_admin_gone).\n"),
    {module, nova_admin_gone} = load(File),
    ok = file:delete(File),
    try
        ?assertEqual({status, 404}, code(~"nova_admin_gone"))
    after
        code:purge(nova_admin_gone),
        code:delete(nova_admin_gone)
    end.

code(Module) ->
    nova_admin_code_controller:get_code(#{bindings => #{~"module" => Module}}).

load(File) ->
    case compile:file(File, [binary]) of
        {ok, Module, Bin} when is_binary(Bin) -> code:load_binary(Module, File, Bin)
    end.
