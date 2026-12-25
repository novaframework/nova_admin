%%%-------------------------------------------------------------------
%%% @author Niclas Axelsson <niclas@burbas.se>
%%% @copyright (C) 2024, Niclas Axelsson
%%% Created : 16 Mar 2024 by Niclas Axelsson <niclas@burbas.se>
%%%-------------------------------------------------------------------
-module(nova_admin_trace_db).
-moduledoc """
Registered gen_server that keeps the list of request paths being traced.

The trace websocket marks a path when a browser asks to trace it, and
`nova_admin_trace_plugin` asks this server on every request whether the
request path is marked. State lives in memory only and is lost on restart.
""".

-behaviour(gen_server).

%% API
-export([
         start_link/0,
         set_mark/3,
         unset_mark/3,
         get_mark/2
        ]).

%% gen_server callbacks
-export([
         init/1,
         handle_call/3,
         handle_cast/2,
         handle_info/2,
         terminate/2,
         code_change/3,
         format_status/2
        ]).

-define(SERVER, ?MODULE).

-record(state, {
                apis = []
               }).

-record(trace_entry, {
                      hash,
                      callers,
                      method,
                      path
                     }).

%%%===================================================================
%%% API
%%%===================================================================

-doc "Starts the server, registered locally as `nova_admin_trace_db`.".
-spec start_link() -> {ok, Pid :: pid()} |
          {error, Error :: {already_started, pid()}} |
          {error, Error :: term()} |
          ignore.
start_link() ->
    gen_server:start_link({local, ?SERVER}, ?MODULE, [], []).

-doc """
Marks `Path` as traced on behalf of the process `Caller`. `Method` is stored
but not used when looking a mark up. Always returns `ok`.
""".
-spec set_mark(Caller :: pid(), Method :: term(), Path :: binary()) -> ok.
set_mark(Caller, Method, Path) ->
    gen_server:call(?SERVER, {set_mark, Caller, Method, Path}).

-doc """
Deletes the entry `{Caller, Method, Path}` and returns `ok`. Marks are stored
by `set_mark/3` with path and method in the opposite order, so this does not
currently remove a mark set through `set_mark/3`.
""".
-spec unset_mark(Caller :: pid(), Method :: term(), Path :: binary()) -> ok.
unset_mark(Caller, Method, Path) ->
    gen_server:call(?SERVER, {unset_mark, Caller, Method, Path}).

-doc """
Returns `true` if any process has marked `Path`, otherwise `false`.
`Method` is ignored.
""".
-spec get_mark(Method :: term(), Path :: binary()) -> boolean().
get_mark(Method, Path) ->
    gen_server:call(?SERVER, {get_mark, Method, Path}).
%%%===================================================================
%%% gen_server callbacks
%%%===================================================================

%%--------------------------------------------------------------------
%% @private
%% @doc
%% Initializes the server
%% @end
%%--------------------------------------------------------------------
-doc false.
-spec init(Args :: term()) -> {ok, State :: term()} |
          {ok, State :: term(), Timeout :: timeout()} |
          {ok, State :: term(), hibernate} |
          {stop, Reason :: term()} |
          ignore.
init([]) ->
    process_flag(trap_exit, true),
    {ok, #state{}}.

%%--------------------------------------------------------------------
%% @private
%% @doc
%% Handling call messages
%% @end
%%--------------------------------------------------------------------
-doc false.
-spec handle_call(Request :: term(), From :: {pid(), term()}, State :: term()) ->
          {reply, Reply :: term(), NewState :: term()} |
          {reply, Reply :: term(), NewState :: term(), Timeout :: timeout()} |
          {reply, Reply :: term(), NewState :: term(), hibernate} |
          {noreply, NewState :: term()} |
          {noreply, NewState :: term(), Timeout :: timeout()} |
          {noreply, NewState :: term(), hibernate} |
          {stop, Reason :: term(), Reply :: term(), NewState :: term()} |
          {stop, Reason :: term(), NewState :: term()}.
handle_call({get_mark, Method, Path}, _From, State = #state{apis = APIs}) ->
    %% Caulculate the hash
    logger:info("APIs: ~p", [APIs]),
    Res = lists:any(fun({_, X, _}) -> X == Path end, APIs),
    logger:info("Res: ~p", [Res]),
    {reply, Res, State};
handle_call({unset_mark, Caller, Method, Path}, _From, State = #state{apis = APIs}) ->
    %% Caulculate the hash
    APIs0 = lists:delete({Caller, Method, Path}, APIs),
    {reply, ok, State#state{apis = APIs0}};
handle_call({set_mark, Caller, Method, Path}, _From, State = #state{apis = APIs}) ->
    {reply, ok, State#state{apis = [{Caller, Path, Method}|APIs]}}.

%%--------------------------------------------------------------------
%% @private
%% @doc
%% Handling cast messages
%% @end
%%--------------------------------------------------------------------
-doc false.
-spec handle_cast(Request :: term(), State :: term()) ->
          {noreply, NewState :: term()} |
          {noreply, NewState :: term(), Timeout :: timeout()} |
          {noreply, NewState :: term(), hibernate} |
          {stop, Reason :: term(), NewState :: term()}.
handle_cast(_Request, State) ->
    {noreply, State}.

%%--------------------------------------------------------------------
%% @private
%% @doc
%% Handling all non call/cast messages
%% @end
%%--------------------------------------------------------------------
-doc false.
-spec handle_info(Info :: timeout() | term(), State :: term()) ->
          {noreply, NewState :: term()} |
          {noreply, NewState :: term(), Timeout :: timeout()} |
          {noreply, NewState :: term(), hibernate} |
          {stop, Reason :: normal | term(), NewState :: term()}.
handle_info(_Info, State) ->
    {noreply, State}.

%%--------------------------------------------------------------------
%% @private
%% @doc
%% This function is called by a gen_server when it is about to
%% terminate. It should be the opposite of Module:init/1 and do any
%% necessary cleaning up. When it returns, the gen_server terminates
%% with Reason. The return value is ignored.
%% @end
%%--------------------------------------------------------------------
-doc false.
-spec terminate(Reason :: normal | shutdown | {shutdown, term()} | term(),
                State :: term()) -> any().
terminate(_Reason, _State) ->
    ok.

%%--------------------------------------------------------------------
%% @private
%% @doc
%% Convert process state when code is changed
%% @end
%%--------------------------------------------------------------------
-doc false.
-spec code_change(OldVsn :: term() | {down, term()},
                  State :: term(),
                  Extra :: term()) -> {ok, NewState :: term()} |
          {error, Reason :: term()}.
code_change(_OldVsn, State, _Extra) ->
    {ok, State}.

%%--------------------------------------------------------------------
%% @private
%% @doc
%% This function is called for changing the form and appearance
%% of gen_server status when it is returned from sys:get_status/1,2
%% or when it appears in termination error logs.
%% @end
%%--------------------------------------------------------------------
-doc false.
-spec format_status(Opt :: normal | terminate,
                    Status :: list()) -> Status :: term().
format_status(_Opt, Status) ->
    Status.

%%%===================================================================
%%% Internal functions
%%%===================================================================

% Function to serialize a binary to an integer
binary_to_integer(Binary) ->
    binary_to_integer(Binary, 0, size(Binary) * 8).

binary_to_integer(<<Byte:8, Rest/binary>>, Acc, BitsLeft) when BitsLeft > 0 ->
    % Shift the accumulated value by 8 bits and add the new byte
    NewAcc = (Acc bsl 8) bor Byte,
    % Recurse with the rest of the binary
    binary_to_integer(Rest, NewAcc, BitsLeft - 8);

binary_to_integer(_, Acc, _) ->
    % Return the final accumulated value
    Acc.
