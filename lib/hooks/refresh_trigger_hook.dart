import 'package:global_state_hook/global_state_hook.dart';

GlobalHookResult<int> useRefreshTrigger() =>
    useGlobalState<int>('refresh-trigger', 0);
