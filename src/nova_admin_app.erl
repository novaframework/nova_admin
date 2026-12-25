-module(nova_admin_app).
-moduledoc """
OTP application callback module for nova_admin. Starts `nova_admin_sup` and,
when `debug_toolbar` is enabled, installs the debug toolbar handler (see
`nova_admin_handler`).
""".

-behaviour(application).

%% Application callbacks
-export([start/2, prep_stop/1, stop/1]).

%%====================================================================
%% API
%%====================================================================

-doc false.
start(_StartType, _StartArgs) ->
    {ok, Pid} = nova_admin_sup:start_link(),
    ok = nova_admin_handler:install(),
    {ok, Pid}.

%%--------------------------------------------------------------------
-doc false.
prep_stop(State) ->
    ok = nova_admin_handler:uninstall(),
    State.

-doc false.
stop(_State) ->
    ok.

%%====================================================================
%% Internal functions
%%====================================================================
