import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/studio_controls.dart';
import '../manager/server_check_cubit.dart';

class ServerCheck extends StatelessWidget {
  const ServerCheck({super.key, required this.create});

  final ServerCheckCubit Function()? create;

  @override
  Widget build(BuildContext context) {
    final factory = create;
    if (factory == null) return const _ServerCheckCard();
    return BlocProvider(
      create: (_) => factory(),
      child: BlocBuilder<ServerCheckCubit, ServerCheckState>(
        builder: (context, state) => _ServerCheckCard(
          status: state,
          onCheck: context.read<ServerCheckCubit>().check,
        ),
      ),
    );
  }
}

class _ServerCheckCard extends StatelessWidget {
  const _ServerCheckCard({
    this.status = ServerCheckState.initial,
    this.onCheck,
  });

  final ServerCheckState status;
  final VoidCallback? onCheck;

  @override
  Widget build(BuildContext context) {
    final ar = Directionality.of(context) == TextDirection.rtl;
    return StudioCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          StudioButton(
            label: ar ? 'اختبار الاتصال بالخادم' : 'Check server connection',
            outlined: true,
            busy: status == ServerCheckState.checking,
            onPressed: onCheck,
            icon: Icons.wifi,
          ),
          if (status case ServerCheckState.online || ServerCheckState.offline)
            Semantics(
              liveRegion: true,
              child: Padding(
                padding: const EdgeInsets.only(top: StudioSpace.s),
                child: Text(
                  status == ServerCheckState.online
                      ? (ar ? 'خادم رؤية متصل.' : 'ROEYA server is reachable.')
                      : (ar
                            ? 'تعذر الاتصال بخادم رؤية. تحقق من تشغيل الخادم والاتصال به.'
                            : 'ROEYA server is unreachable. Check that the server is running and connected.'),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
