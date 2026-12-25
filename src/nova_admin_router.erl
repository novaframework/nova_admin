-module(nova_admin_router).
-moduledoc """
Nova router for the nova_admin pages.

All HTTP routes have `security => false` and run the `nova_request_plugin`
(bindings and query string parsing) and `nova_admin_trace_plugin` pre-request
plugins. The `/trace` websocket route runs no plugins.
""".
-behaviour(nova_router).

-export([
         routes/1
        ]).

%% The Environment-variable is defined in your sys.config in {nova, [{environment, Value}]}
-doc """
Returns the route groups. The environment is ignored.

| Method | Path | Controller |
|---|---|---|
| GET | `/` | `nova_admin_main_controller:index/1` |
| GET | `/route_table` | `nova_admin_main_controller:route_table/1` |
| GET | `/processes` | `nova_admin_processes_controller:index/1` |
| GET | `/processes/:pid` | `nova_admin_processes_controller:process_info/1` |
| GET | `/ports` | `nova_admin_ports_controller:index/1` |
| GET | `/tables` | `nova_admin_tv_controller:index/1` |
| POST | `/trace/set` | `nova_admin_trace_controller:set_trace/1` |
| DELETE | `/trace/remove/:id` | `nova_admin_trace_controller:remove_trace/1` |
| GET | `/code/:module` | `nova_admin_code_controller:get_code/1` |
| GET | `/assets/[...]` | static files from `priv/assets` |
| websocket | `/trace` | `nova_admin_trace_controller` |
""".
-spec routes(Environment :: atom()) -> [map()].
routes(_Environment) ->
    [#{prefix => "",
       security => false,
       plugins => [{pre_request, nova_request_plugin, #{parse_bindings => true, parse_qs => true}},
                   {pre_request, nova_admin_trace_plugin, #{}}],
       routes => [
                  {"/", { nova_admin_main_controller, index}, #{methods => [get]}},
                  {"/route_table", { nova_admin_main_controller, route_table }, #{methods => [get]}},
                  {"/processes", { nova_admin_processes_controller, index }, #{methods => [get]}},
                  {"/processes/:pid", { nova_admin_processes_controller, process_info }, #{methods => [get]}},
                  {"/ports", { nova_admin_ports_controller, index }, #{methods => [get]}},
                  {"/tables", { nova_admin_tv_controller, index }, #{methods => [get]}},
                  {"/trace/set", { nova_admin_trace_controller, set_trace }, #{methods => [post]}},
                  {"/trace/remove/:id", { nova_admin_trace_controller, remove_trace }, #{methods => [delete]}},
                  {"/code/:module", {nova_admin_code_controller, get_code}, #{methods => [get]}},
                  {"/assets/[...]", "assets"}
                 ]
      },
     #{prefix => "",
       security => false,
       plugins => [],
       routes => [
                  {"/trace", nova_admin_trace_controller, #{protocol => ws}}
                 ]
      }
    ].
