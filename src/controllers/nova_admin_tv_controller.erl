-module(nova_admin_tv_controller).
-moduledoc "Controller for the ETS table view.".
-export([
         index/1
        ]).

-doc """
`GET /tables`. Renders the `nova_admin_tv` view with `tables`, a list of maps
from `observer_backend:get_table_list/2` for ETS tables (system and unreadable
tables hidden), with `owner` and `id` converted to strings (`id` is empty for
named tables).
""".
-spec index(Req :: cowboy_req:req()) -> {ok, [{tables, [map()]}]}.
index(_Req) ->
    Tables = [ maps:from_list(X) || X <- observer_backend:get_table_list(ets, [{sys_hidden, true}, {unread_hidden, true}]) ],
    Tables0 = lists:map(fun(A = #{id := Id, owner := Owner}) ->
                                Id0 = maybe_convert_id(Id),
                                A#{owner => erlang:pid_to_list(Owner), id => Id0}
                        end, Tables),
    {ok, [{tables, Tables0}]}.


maybe_convert_id(ignore) ->
    "";
maybe_convert_id(Ref) ->
    erlang:ref_to_list(Ref).
