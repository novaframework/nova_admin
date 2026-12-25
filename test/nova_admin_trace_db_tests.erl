-module(nova_admin_trace_db_tests).

-include_lib("eunit/include/eunit.hrl").

db_test_() ->
    {foreach, fun start/0, fun stop/1, [
        fun unset/0,
        fun method/0,
        fun wildcard/0
    ]}.

start() ->
    {ok, Pid} = nova_admin_trace_db:start_link(),
    unlink(Pid),
    Pid.

stop(Pid) ->
    gen_server:stop(Pid).

unset() ->
    ok = nova_admin_trace_db:set_mark(self(), '_', ~"/a"),
    ?assert(nova_admin_trace_db:get_mark('_', ~"/a")),
    ok = nova_admin_trace_db:unset_mark(self(), '_', ~"/a"),
    ?assertNot(nova_admin_trace_db:get_mark('_', ~"/a")).

method() ->
    ok = nova_admin_trace_db:set_mark(self(), ~"GET", ~"/a"),
    ?assert(nova_admin_trace_db:get_mark(~"GET", ~"/a")),
    ?assertNot(nova_admin_trace_db:get_mark(~"POST", ~"/a")),
    ?assert(nova_admin_trace_db:get_mark('_', ~"/a")),
    ?assertNot(nova_admin_trace_db:get_mark(~"GET", ~"/b")).

wildcard() ->
    ok = nova_admin_trace_db:set_mark(self(), '_', ~"/a"),
    ?assert(nova_admin_trace_db:get_mark(~"POST", ~"/a")).
