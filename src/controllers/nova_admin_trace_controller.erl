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
set_trace(Req) ->
    ok.

-doc "`DELETE /trace/remove/:id`. Not implemented: returns `ok`, which Nova does not accept as a controller result.".
-spec remove_trace(Req :: cowboy_req:req()) -> ok.
remove_trace(Req) ->
    ok.

-doc "Websocket upgrade callback; returns `{ok, State}` unchanged.".
-spec init(State :: map()) -> {ok, map()}.
init(Req) ->
    {ok, Req}.

-doc "Websocket init callback; replaces the state with `#{traces => 0}`.".
-spec websocket_init(State :: map()) -> {ok, #{traces := 0}}.
websocket_init(State) ->
    {ok, #{traces => 0}}.

-doc """
Handles a `register` or `deregister` JSON text frame as described in the
module doc and returns `{ok, State}`. A frame without `action` is logged and
ignored. The handler crashes on a frame that is not a JSON object, has no
`path`, or has an unknown `action`.
""".
-spec websocket_handle({text, binary()}, State :: map()) -> {ok, map()}.
websocket_handle({text, Msg}, State = #{traces := Traces}) ->
    logger:info("Recevied message: ~p", [Msg]),
    {ok, #{} = Data} = thoas:decode(Msg),
    logger:info("Decoded message: ~p", [Data]),
    Path = maps:get(<<"path">>, Data),
    case maps:get(<<"action">>, Data, undefined) of
        undefined ->
            logger:info("Invalid message: ~p", [Msg]);
        <<"register">> ->
            %% We are currently only supporting tracing on all methods
            nova_admin_trace_db:set_mark(self(), '_', Path),
            nova_pubsub:join(Path),
            logger:info("Registering trace: ~p", [Data]);
        <<"deregister">> ->
            nova_admin_trace_db:unset_mark(self(), '_', Path),
            nova_pubsub:leave(maps:get(<<"path">>, Data)),
            logger:info("Deregistering trace: ~p", [Data])
    end,
    {ok, State}.

-doc """
Forwards a trace event received from `nova_pubsub` to the client as a JSON
text frame. A `{text, Msg}` message is ignored.
""".
-spec websocket_info({text, binary()} | {nova_pubsub, nova_pubsub:channel(), pid(), string(), map()},
                     State :: map()) -> {ok, map()} | {reply, {text, binary()}, map()}.
websocket_info({text, Msg}, State) ->
    {ok, State};
websocket_info({nova_pubsub, Path, _From, "trace", Payload}, State) ->
    logger:info("Received trace message: ~p", [Payload]),
    Payload0 = thoas:encode(Payload),
    {reply, {text, Payload0}, State}.

-doc "Websocket terminate callback; returns `ok`.".
-spec terminate(Reason :: term(), PartialReq :: map(), State :: map()) -> ok.
terminate(_Reason, _PartialReq, _State) ->
    ok.
