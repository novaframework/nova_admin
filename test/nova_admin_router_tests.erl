-module(nova_admin_router_tests).

-include_lib("eunit/include/eunit.hrl").

paths_test() ->
    Paths = [Path || #{routes := Routes} <- nova_admin_router:routes(dev), {Path, _, _} <- Routes],
    ?assertEqual(
        ["/", "/route_table", "/processes", "/processes/:pid", "/ports", "/tables",
         "/code/:module", "/trace"],
        Paths
    ).
