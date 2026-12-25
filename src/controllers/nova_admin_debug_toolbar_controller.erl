-module(nova_admin_debug_toolbar_controller).
-moduledoc "Supplies the template variables for the debug toolbar overlay rendered by `nova_admin_handler:debug_toolbar/3`.".
-export([
         overlay/1
        ]).

-doc "Returns `{ok, #{}}`: the overlay currently has no variables.".
-spec overlay(Req :: cowboy_req:req()) -> {ok, #{}}.
overlay(_Req) ->
    {ok, #{}}.
