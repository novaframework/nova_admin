-module(nova_admin_main_controller).
-export([
         index/1,
         route_table/1,
         tree/1
        ]).

-include_lib("nova/include/nova_router.hrl").

index(_Req) ->
    SysInfo = observer_backend:sys_info(),
    Uptime = observer_lib:to_str({time_ms, proplists:get_value(uptime, SysInfo)}),
    {ok, [{sys_info, SysInfo}, {uptime, Uptime}]}.


route_table(_Req) ->
    Routes = nova_routing_trie:routes(persistent_term:get(nova_dispatch)),
    {ok, [{routes, thoas:encode(tree(Routes))}], #{view => nova_admin_routes}}.

tree(Routes) ->
    Host = host([H || {H, _, _, _} <- Routes]),
    Root = insert_all([{P, C, V} || {H, P, C, V} <- Routes, H =:= Host], new_node()),
    #{~"text" => to_string(Host), ~"children" => root(Root)}.

host([]) -> '_';
host(Hosts) ->
    case lists:member('_', Hosts) of
        true -> '_';
        false -> hd(lists:sort(Hosts))
    end.

new_node() -> #{children => #{}, methods => [], endpoint => false}.

insert_all([], Node) -> Node;
insert_all([{Path, Comparator, Payload} | Tl], Node) ->
    insert_all(Tl, insert(segments(Path), methods(Comparator, Payload), Node)).

segments(Code) when is_integer(Code) -> [to_string(Code)];
segments(Path) -> binary:split(Path, ~"/", [global, trim_all]).

insert([], Methods, Node = #{methods := Old}) ->
    Node#{methods := Methods ++ Old, endpoint := true};
insert([Segment | Rest], Methods, Node = #{children := Children}) ->
    Child = maps:get(Segment, Children, new_node()),
    Node#{children := Children#{Segment => insert(Rest, Methods, Child)}}.

methods(Comparator, #nova_handler_value{module = Module, function = Function,
                                        secure = Secure, app = App}) ->
    [#{~"method" => to_string(Comparator),
       ~"module" => to_string(Module),
       ~"function" => to_string(Function),
       ~"secure" => secure(Secure),
       ~"app" => to_string(App)}];
methods(_Comparator, _Payload) ->
    [].

secure({Module, Function}) -> <<(to_string(Module))/binary, ":", (to_string(Function))/binary>>;
secure(Secure) -> Secure.

root(Root = #{endpoint := true}) ->
    [node(~"/", Root#{children := #{}}, ~"/") | children(Root, <<>>)];
root(Root) ->
    children(Root, <<>>).

children(#{children := Children}, Prefix) ->
    [node(Segment, Child, <<Prefix/binary, "/", Segment/binary>>)
     || Segment := Child <- maps:iterator(Children, ordered)].

node(Segment, Node = #{methods := Methods, endpoint := Endpoint}, Path) ->
    Text = #{~"route" => Segment, ~"data-path" => Path},
    #{~"HTMLclass" => class(Segment, Endpoint),
      ~"text" => text(Endpoint, Methods, Text),
      ~"children" => children(Node, Path)}.

text(true, Methods, Text) -> Text#{~"data-methods" => thoas:encode(Methods)};
text(false, _Methods, Text) -> Text.

class(~"[...]", _) -> ~"wildcard";
class(<<$:, _/binary>>, _) -> ~"binding";
class(_, true) -> ~"endpoint";
class(_, false) -> ~"".


to_string('_') -> <<"ALL">>;
to_string(S) when is_list(S) -> erlang:list_to_binary(S);
to_string(I) when is_integer(I) ->
    SCode = erlang:integer_to_binary(I),
    << <<"StatusCode: ">>/binary,
       SCode/binary >>;
to_string(A) when is_atom(A) -> erlang:atom_to_binary(A, utf8);
to_string(B) -> B.
