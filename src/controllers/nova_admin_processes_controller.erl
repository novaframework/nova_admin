-module(nova_admin_processes_controller).
-moduledoc "Controller for the process list and per-process details.".
-export([
         index/1,
         process_info/1
        ]).

-doc """
`GET /processes`. Renders the `nova_admin_processes` view with `procs`, one map
per live process holding its `erlang:process_info/1` items and `pid` as a
string. Processes that exit while the list is built are skipped.
""".
-spec index(Req :: map()) -> {ok, [{procs, [map()]}]}.
index(_Req) ->
    Processes = [ maps:put(pid, erlang:pid_to_list(Pid), maps:from_list(Info)) || Pid <- erlang:processes(),
                                                                                  Info <- [erlang:process_info(Pid)],
                                                                                  is_list(Info)],
    {ok, [{procs, Processes}]}.

-doc """
`GET /processes/:pid`. The `pid` binding is a pid, optionally percent-encoded, such as
`%3C0.123.0%3E`. Returns `{json, Info}` with the process's
`erlang:process_info/1` items as a map, converted with
`nova_admin_utils:to_json/1`; `{status, 404}` if the process is not alive;
`{status, 400}` if the binding is not a valid pid.
""".
-spec process_info(Req :: map()) -> {json, map()} | {status, 400 | 404}.
process_info(#{bindings := #{<<"pid">> := Pid}}) ->
    case parse_pid(Pid) of
        {ok, Pid0} ->
            case erlang:process_info(Pid0) of
                ProcInfo when is_list(ProcInfo) ->
                    MapInfo = maps:from_list(ProcInfo),
                    logger:info("Pid: ~p", [MapInfo]),
                    {json, nova_admin_utils:to_json(MapInfo)};
                undefined ->
                    {status, 404}
            end;
        error ->
            {status, 400}
    end.

parse_pid(Encoded) ->
    try uri_string:percent_decode(Encoded) of
        Decoded when is_binary(Decoded) -> to_pid(Decoded);
        _ -> error
    catch
        throw:{error, invalid_percent_encoding, _} -> error
    end.

to_pid(Bin) ->
    try
        {ok, erlang:list_to_pid(erlang:binary_to_list(Bin))}
    catch
        error:badarg -> error
    end.
