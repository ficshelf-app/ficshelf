import 'package:fic_tracker/hooks/global_state_hook.dart';

GlobalHookResult<int> useRefreshTrigger() =>
    useGlobalState<int>('refresh-trigger', 0);
