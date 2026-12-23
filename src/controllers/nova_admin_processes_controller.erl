-module(nova_admin_processes_controller).
-export([
         index/1,
         process_info/1
        ]).


index(_Req) ->
    Processes = [ maps:put(pid, erlang:pid_to_list(Pid), maps:from_list(Info)) || Pid <- erlang:processes(),
                                                                                  Info <- [erlang:process_info(Pid)],
                                                                                  is_list(Info)],
    {ok, [{procs, Processes}]}.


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
