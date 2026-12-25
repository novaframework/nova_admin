-module(nova_admin_main_controller_tests).

-include_lib("eunit/include/eunit.hrl").
-include_lib("nova/include/nova_router.hrl").

handler(Function) ->
    #nova_handler_value{app = demo, module = demo_controller, function = Function}.

decode(Json) ->
    case thoas:decode(Json) of
        {ok, List} when is_list(List) -> [M || M <- List, is_map(M)]
    end.

nested_test() ->
    Routes = [{'_', ~"/users", ~"GET", handler(list)},
              {'_', ~"/users/:id", ~"GET", handler(show)},
              {'_', ~"/users/:id", ~"DELETE", handler(delete)}],
    #{~"text" := ~"ALL", ~"children" := [Users]} = nova_admin_main_controller:tree(Routes),
    #{~"HTMLclass" := ~"endpoint",
      ~"text" := #{~"route" := ~"users", ~"data-path" := ~"/users"},
      ~"children" := [Id]} = Users,
    #{~"HTMLclass" := ~"binding",
      ~"text" := #{~"data-path" := ~"/users/:id", ~"data-methods" := Methods}} = Id,
    ?assertEqual([~"DELETE", ~"GET"], lists:sort([maps:get(~"method", M) || M <- decode(Methods)])).

intermediate_test() ->
    Routes = [{'_', ~"/api/v1/ping", ~"GET", handler(ping)}],
    #{~"children" := [Api]} = nova_admin_main_controller:tree(Routes),
    ?assertEqual(~"", maps:get(~"HTMLclass", Api)),
    ?assertNot(maps:is_key(~"data-methods", maps:get(~"text", Api))).

root_and_status_test() ->
    Routes = [{'_', ~"/", ~"GET", handler(index)},
              {'_', 404, '_', handler(not_found)},
              {'_', ~"/static/[...]", '_', handler(files)}],
    #{~"children" := Children} = nova_admin_main_controller:tree(Routes),
    Paths = [maps:get(~"data-path", maps:get(~"text", C)) || C <- Children],
    ?assertEqual([~"/", ~"/StatusCode: 404", ~"/static"], Paths),
    [_, _, Static] = Children,
    ?assertMatch([#{~"HTMLclass" := ~"wildcard"}], maps:get(~"children", Static)).

secure_test() ->
    Value = (handler(x))#nova_handler_value{secure = {auth, check}},
    #{~"children" := [Node]} = nova_admin_main_controller:tree([{'_', ~"/x", ~"GET", Value}]),
    [Method] = decode(maps:get(~"data-methods", maps:get(~"text", Node))),
    ?assertEqual(~"auth:check", maps:get(~"secure", Method)).

empty_test() ->
    ?assertEqual(#{~"text" => ~"ALL", ~"children" => []}, nova_admin_main_controller:tree([])).
