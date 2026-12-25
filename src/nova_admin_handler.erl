-module(nova_admin_handler).
-moduledoc """
Nova response handler for `{ok, ...}` controller returns that renders the
debug toolbar overlay in place of the controller's view.

It is off by default. Set `{nova_admin, [{debug_toolbar, true}]}` to have
nova_admin register it when it starts. Nova has one `ok` handler per node, so
this replaces Nova's `ok` handler for every Nova application on the node, not
only nova_admin. Nova's handler is put back when nova_admin stops.
""".
-export([
         install/0,
         uninstall/0,
         debug_toolbar/3
        ]).

-doc """
Registers `debug_toolbar/3` as Nova's `ok` handler when the `debug_toolbar`
application environment value of nova_admin is `true`. Does nothing otherwise.
Returns `ok`.
""".
-spec install() -> ok.
install() ->
    case enabled() of
        true -> replace(fun ?MODULE:debug_toolbar/3);
        false -> ok
    end.

-doc "Puts Nova's own `ok` handler back if `install/0` replaced it. Returns `ok`.".
-spec uninstall() -> ok.
uninstall() ->
    case enabled() of
        true -> replace(fun nova_basic_handler:handle_ok/3);
        false -> ok
    end.

enabled() ->
    application:get_env(nova_admin, debug_toolbar, false) =:= true.

replace(Handler) ->
    ok = nova_handlers:unregister_handler(ok),
    ok = nova_handlers:register_handler(ok, Handler).

-doc """
Handles an `{ok, Variables}` or `{ok, Variables, Options}` controller return.

When the request query string has `d=1` the controller's own view is rendered
with `Variables` (any `Options` are dropped). Otherwise the
`nova_admin_debug_toolbar` view is rendered with the variables returned by
`nova_admin_debug_toolbar_controller:overlay/1`. Returns `{ok, Req}` as
produced by Nova's basic `ok` handler.
""".
-spec debug_toolbar({ok, Variables :: map() | list()} | {ok, Variables :: map() | list(), Options :: map()},
                    Callback :: function(), Req :: cowboy_req:req()) -> {ok, cowboy_req:req()}.
debug_toolbar({ok, Variables}, Callback, Req) ->
    debug_toolbar({ok, Variables, #{}}, Callback, Req);
debug_toolbar({ok, Variables, _Options}, Callback, Req = #{parsed_qs := #{<<"d">> := <<"1">>}}) ->
    %% Fetches the regular view
    nova_basic_handler:handle_ok({ok, Variables}, Callback, Req);
debug_toolbar({ok, _Variables, _Options}, _Callback, Req) ->
    {ok, DebugToolbarVars} = nova_admin_debug_toolbar_controller:overlay(Req),
    nova_basic_handler:handle_ok({ok, DebugToolbarVars, #{view => nova_admin_debug_toolbar}},
                                 fun nova_admin_debug_toolbar_controller:overlay/1, Req).




get_view_name(Mod) when is_atom(Mod) ->
    StrName = get_view_name(erlang:atom_to_list(Mod)),
    erlang:list_to_atom(StrName);
get_view_name([$_, $c, $o, $n, $t, $r, $o, $l, $l, $e, $r]) ->
    "_dtl";
get_view_name([H|T]) ->
    [H|get_view_name(T)].
