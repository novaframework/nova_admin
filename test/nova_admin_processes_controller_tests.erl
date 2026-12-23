-module(nova_admin_processes_controller_tests).

-include_lib("eunit/include/eunit.hrl").

live_pid_test() ->
    ?assertMatch({json, #{status := _}}, info(list_to_binary(pid_to_list(self())))).

dead_pid_test() ->
    {Pid, Ref} = spawn_monitor(fun() -> ok end),
    receive
        {'DOWN', Ref, process, Pid, _} -> ok
    end,
    ?assertEqual({status, 404}, info(list_to_binary(pid_to_list(Pid)))).

encoded_pid_test() ->
    Encoded = uri_string:quote(list_to_binary(pid_to_list(self()))),
    ?assertMatch({json, #{status := _}}, info(Encoded)).

not_a_pid_test() ->
    ?assertEqual({status, 400}, info(~"not-a-pid")).

bad_encoding_test() ->
    ?assertEqual({status, 400}, info(~"%zz")).

index_test() ->
    {ok, [{procs, Procs}]} = nova_admin_processes_controller:index(#{}),
    ?assert(length(Procs) > 0).

info(Pid) ->
    nova_admin_processes_controller:process_info(#{bindings => #{~"pid" => Pid}}).
