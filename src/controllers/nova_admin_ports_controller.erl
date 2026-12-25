-module(nova_admin_ports_controller).
-moduledoc "Controller for the ports view.".
-export([
         index/1
        ]).

-doc """
`GET /ports`. Renders the `nova_admin_ports` view with `ports`, a list of maps
from `observer_backend:get_port_list/0` in which `port_id` and `connected` are
converted to strings.
""".
-spec index(Req :: cowboy_req:req()) -> {ok, [{ports, [map()]}]}.
index(_Req) ->
    Ports = [ maps:from_list(X) || X <- observer_backend:get_port_list()],
    Ports0 = lists:map(fun(A = #{port_id := PortId, connected := Connected}) ->
                               A#{port_id => port_to_list(PortId), connected => erlang:pid_to_list(Connected)}
                       end, Ports),
    {ok, [{ports, Ports0}]}.
