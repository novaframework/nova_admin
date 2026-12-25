-module(nova_admin_trace_controller_tests).

-include_lib("eunit/include/eunit.hrl").

invalid_test_() ->
    [?_assertEqual({ok, #{traces => 0}}, handle(Frame)) || Frame <- [
        {text, ~"not json"},
        {text, ~"[1, 2]"},
        {text, ~"{\"action\": \"register\"}"},
        {text, ~"{\"path\": \"/a\"}"},
        {text, ~"{\"action\": \"explode\", \"path\": \"/a\"}"},
        {text, ~"{\"action\": \"register\", \"path\": 1}"},
        {binary, ~"x"},
        ping
    ]].

register_test_() ->
    {setup, fun start/0, fun stop/1, fun() ->
        ?assertEqual({ok, #{traces => 0}}, handle({text, ~"{\"action\": \"register\", \"path\": \"/a\"}"})),
        ?assert(nova_admin_trace_db:get_mark('_', ~"/a")),
        ?assertEqual([self()], pg:get_members(nova_scope, ~"/a")),
        ?assertEqual({ok, #{traces => 0}}, handle({text, ~"{\"action\": \"deregister\", \"path\": \"/a\"}"})),
        ?assertNot(nova_admin_trace_db:get_mark('_', ~"/a")),
        ?assertEqual([], pg:get_members(nova_scope, ~"/a"))
    end}.

start() ->
    {ok, Pg} = pg:start(nova_scope),
    {ok, Db} = nova_admin_trace_db:start_link(),
    unlink(Pg),
    unlink(Db),
    {Pg, Db}.

stop({Pg, Db}) ->
    gen_server:stop(Db),
    gen_server:stop(Pg).

handle(Frame) ->
    nova_admin_trace_controller:websocket_handle(Frame, #{traces => 0}).
