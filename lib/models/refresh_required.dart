import 'package:fic_tracker/global_state_hook.dart';

GlobalHookResult<int> useRefreshTrigger() =>
    useGlobalState<int>('refresh-trigger', 0);
