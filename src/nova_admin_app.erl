-module(nova_admin_app).
-moduledoc "OTP application callback module for nova_admin. Starts `nova_admin_sup`.".

-behaviour(application).

%% Application callbacks
-export([start/2, stop/1]).

%%====================================================================
%% API
%%====================================================================

-doc false.
start(_StartType, _StartArgs) ->
    nova_admin_sup:start_link().

%%--------------------------------------------------------------------
-doc false.
stop(_State) ->
    ok.

%%====================================================================
%% Internal functions
%%====================================================================
