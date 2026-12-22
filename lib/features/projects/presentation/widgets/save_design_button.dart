import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:roeya/features/design/domain/entities/design_input.dart';
import 'package:roeya/features/design/domain/entities/design_result.dart';
import 'package:roeya/features/projects/presentation/manager/projects_cubit.dart';

class SaveDesignButton extends StatelessWidget {
  const SaveDesignButton({
    super.key,
    required this.input,
    required this.result,
  });
  final DesignInput input;
  final DesignResult result;

  @override
  Widget build(BuildContext context) {
    final ar = Directionality.of(context) == TextDirection.rtl;
    return BlocSelector<ProjectsCubit, ProjectsState, bool>(
      selector: (state) => state.busy,
      builder: (context, busy) => TextButton.icon(
        icon: busy
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.bookmark_add_outlined),
        label: Text(ar ? 'حفظ في مشاريعي' : 'Save to my projects'),
        onPressed: busy
            ? null
            : () async {
                final cubit = context.read<ProjectsCubit>();
                await cubit.save(input, result);
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      cubit.state.saved
                          ? (ar ? 'تم حفظ المشروع' : 'Project saved')
                          : (ar
                                ? 'لم يكتمل الحفظ. تحقق من الاتصال والتخزين.'
                                : 'Save did not complete. Check your connection and storage.'),
                    ),
                  ),
                );
              },
      ),
    );
  }
}
