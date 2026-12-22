import 'package:material_ui/material_ui.dart';

class ProjectTitleDialog extends StatefulWidget {
  const ProjectTitleDialog({
    super.key,
    required this.title,
    required this.arabic,
  });
  final String title;
  final bool arabic;
  @override
  State<ProjectTitleDialog> createState() => _ProjectTitleDialogState();
}

class _ProjectTitleDialogState extends State<ProjectTitleDialog> {
  late final _controller = TextEditingController(text: widget.title);
  final _form = GlobalKey<FormState>();
  void _save() {
    if (_form.currentState!.validate()) {
      Navigator.pop(context, _controller.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.arabic ? 'اسم المشروع' : 'Project name'),
    content: Form(
      key: _form,
      child: TextFormField(
        controller: _controller,
        maxLength: 200,
        autofocus: true,
        textInputAction: TextInputAction.done,
        onFieldSubmitted: (_) => _save(),
        validator: (value) => value == null || value.trim().isEmpty
            ? (widget.arabic ? 'أدخل اسم المشروع.' : 'Enter a project name.')
            : null,
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(widget.arabic ? 'إلغاء' : 'Cancel'),
      ),
      TextButton(onPressed: _save, child: Text(widget.arabic ? 'حفظ' : 'Save')),
    ],
  );
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}
