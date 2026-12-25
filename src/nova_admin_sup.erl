-module(nova_admin_sup).
-moduledoc "Top-level supervisor. Runs `nova_admin_trace_db` as a permanent worker under a `one_for_one` strategy.".

-behaviour(supervisor).

%% API
-export([start_link/0]).

%% Supervisor callbacks
-export([init/1]).

-define(SERVER, ?MODULE).

%%====================================================================
%% API functions
%%====================================================================

-doc false.
start_link() ->
    supervisor:start_link({local, ?SERVER}, ?MODULE, []).

%%====================================================================
%% Supervisor callbacks
%%====================================================================

%% Child :: {Id,StartFunc,Restart,Shutdown,Type,Modules}
-doc false.
init([]) ->
    SupFlags = #{strategy => one_for_one,
                 intensity => 1,
                 period => 5},

    {ok, { SupFlags, [child(nova_admin_trace_db, worker)]} }.

%%====================================================================
%% Internal functions
%%====================================================================
child(SupModule, Type) ->
    #{id => SupModule,
      start => {SupModule, start_link, []},
      restart => permanent,
      shutdown => 5000,
      type => Type,
      modules => [SupModule]}.

child(SupModule) ->
    child(SupModule, supervisor).
