-module(nova_admin_trace_controller).
-moduledoc """
Trace endpoints. The HTTP functions are placeholders; tracing is driven
through the `/trace` websocket handled by the other callbacks.

A websocket client sends JSON text frames `{"action": "register", "path": P}`
or `{"action": "deregister", "path": P}`. Registering marks `P` in
`nova_admin_trace_db` and subscribes the socket to the `nova_pubsub` channel
`P`; each trace event published by `nova_admin_trace_plugin` is then sent to
the client as a JSON text frame.
""".
-include_lib("kernel/include/logger.hrl").

-export([
         set_trace/1,
         remove_trace/1,
         init/1,
         websocket_init/1,
         websocket_handle/2,
         websocket_info/2,
         terminate/3
        ]).

-doc "`POST /trace/set`. Not implemented: returns `ok`, which Nova does not accept as a controller result.".
-spec set_trace(Req :: cowboy_req:req()) -> ok.
set_trace(_Req) ->
    ok.

-doc "`DELETE /trace/remove/:id`. Not implemented: returns `ok`, which Nova does not accept as a controller result.".
-spec remove_trace(Req :: cowboy_req:req()) -> ok.
remove_trace(_Req) ->
    ok.

-doc "Websocket upgrade callback; returns `{ok, State}` unchanged.".
-spec init(State :: map()) -> {ok, map()}.
init(Req) ->
    {ok, Req}.

-doc "Websocket init callback; replaces the state with `#{traces => 0}`.".
-spec websocket_init(State :: map()) -> {ok, #{traces := 0}}.
websocket_init(_State) ->
    {ok, #{traces => 0}}.

-doc """
Handles a `register` or `deregister` JSON text frame as described in the
module doc and returns `{ok, State}`. Any other frame, including invalid
JSON, a missing or non-string `path` and an unknown `action`, is logged and
ignored.
""".
-spec websocket_handle(nova_websocket:in_frame(), State :: map()) -> {ok, map()}.
websocket_handle({text, Msg}, State) ->
    case thoas:decode(Msg) of
        {ok, #{~"action" := Action, ~"path" := Path}} when is_binary(Path) ->
            action(Action, Path);
        _ ->
            ?LOG_WARNING(#{what => invalid_trace_message})
    end,
    {ok, State};
websocket_handle(_Frame, State) ->
    {ok, State}.

-doc """
Forwards a trace event received from `nova_pubsub` to the client as a JSON
text frame. A `{text, Msg}` message is ignored.
""".
-spec websocket_info({text, binary()} | {nova_pubsub, nova_pubsub:channel(), pid(), string(), map()},
                     State :: map()) -> {ok, map()} | {reply, {text, binary()}, map()}.
websocket_info({text, _Msg}, State) ->
    {ok, State};
websocket_info({nova_pubsub, _Path, _From, "trace", Payload}, State) ->
    logger:info("Received trace message: ~p", [Payload]),
    Payload0 = thoas:encode(Payload),
    {reply, {text, Payload0}, State}.

-doc "Websocket terminate callback; returns `ok`.".
-spec terminate(Reason :: term(), PartialReq :: map(), State :: map()) -> ok.
terminate(_Reason, _PartialReq, _State) ->
    ok.

action(~"register", Path) ->
    ok = nova_admin_trace_db:set_mark(self(), '_', Path),
    ok = nova_pubsub:join(Path),
    ?LOG_INFO(#{what => trace_registered, path => Path});
action(~"deregister", Path) ->
    ok = nova_admin_trace_db:unset_mark(self(), '_', Path),
    _ = nova_pubsub:leave(Path),
    ?LOG_INFO(#{what => trace_deregistered, path => Path});
action(_Action, _Path) ->
    ?LOG_WARNING(#{what => unknown_trace_action}).
