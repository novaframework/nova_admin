-module(nova_admin_handler_tests).

-include_lib("eunit/include/eunit.hrl").

toolbar_test_() ->
    {foreach, fun start/0, fun stop/1, [
        fun disabled/0,
        fun enabled/0,
        fun uninstall/0
    ]}.

start() ->
    {ok, Pid} = nova_handlers:start_link(),
    unlink(Pid),
    Pid.

stop(Pid) ->
    application:unset_env(nova_admin, debug_toolbar),
    gen_server:stop(Pid).

disabled() ->
    ok = nova_admin_handler:install(),
    ?assertEqual({ok, fun nova_basic_handler:handle_ok/3}, handler()).

enabled() ->
    application:set_env(nova_admin, debug_toolbar, true),
    ok = nova_admin_handler:install(),
    ?assertEqual({ok, fun nova_admin_handler:debug_toolbar/3}, handler()).

uninstall() ->
    application:set_env(nova_admin, debug_toolbar, true),
    ok = nova_admin_handler:install(),
    ok = nova_admin_handler:uninstall(),
    ?assertEqual({ok, fun nova_basic_handler:handle_ok/3}, handler()).

handler() ->
    ok = nova_handlers:unregister_handler(nova_admin_handler_tests_flush),
    nova_handlers:get_handler(ok).
