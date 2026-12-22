import '../../data/data_sources/design_options_source.dart';

import 'package:roeya/core/utils/request_cancellation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import 'package:roeya/core/errors/error_handler.dart';
import 'package:roeya/core/errors/failures.dart';
import 'package:roeya/core/services/android_media_service.dart';
import 'package:roeya/core/utils/image_payload.dart';
import 'package:roeya/features/design/data/repos/design_repo.dart';
import 'package:roeya/features/design/domain/entities/design_input.dart';
import 'package:roeya/features/design/domain/entities/design_result.dart';
import 'package:roeya/features/projects/domain/entities/saved_project.dart';

part 'design_state.dart';

@injectable
class DesignCubit extends Cubit<DesignState> {
  DesignCubit(
    this._repository,
    this._media, {
    this.options = const DesignOptionsSource(),
  }) : super(
         DesignState(
           DesignStep.type,
           DesignInput(
             type: null,
             style: null,
             fields: const {},
             palette: const [],
             images: const {},
           ),
         ),
       );

  final DesignRepository _repository;
  final DesignOptionsSource options;

  Future<Map<String, dynamic>> loadOptions() => options.load();
  final AndroidMediaService _media;
  ProjectType? _type;
  String? _style;
  String _language = 'en';
  List<String> _palette = const [];
  final _fields = <DesignField, String>{};
  final _projectDrafts = <ProjectType, Map<DesignField, String>>{};
  final _images = <DesignImageRole, ImagePayload>{};
  final _requiredSavedImages = <DesignImageRole>{};
  DesignStep _step = DesignStep.type;
  DesignResult? _result;
  RequestCancellation? _request;
  bool _mediaBusy = false;

  void openSaved(
    SavedProject project,
    ImagePayload? image, {
    Map<DesignImageRole, ImagePayload> references = const {},
  }) {
    cancel();
    _type = ProjectType.values.where((x) => x.name == project.type).firstOrNull;
    _style = project.input['style'] as String?;
    _language = project.input['language'] == 'ar' ? 'ar' : 'en';
    _palette = (project.input['palette'] as List? ?? []).cast<String>();
    final fields = project.input['fields'] as Map? ?? {};
    _fields.clear();
    for (final field in DesignField.values) {
      if (fields[field.name] is String) {
        _fields[field] = fields[field.name] as String;
      }
    }
    _images
      ..clear()
      ..addAll(references);
    final extensions = project.input['imageExtensions'] as Map? ?? {};
    _requiredSavedImages
      ..clear()
      ..addAll(
        DesignImageRole.values.where(
          (role) => extensions.containsKey(role.name),
        ),
      );
    _step = DesignStep.details;
    _result = project.withImage(image);
    _publish();
  }

  DesignInput _snapshot() => DesignInput(
    type: _type,
    style: _style,
    language: _language,
    fields: _fields,
    palette: _palette,
    images: _images,
  );

  void _publish({DesignFeedback? feedback, Failure? failure}) {
    if (!isClosed) {
      emit(
        DesignState(
          _step,
          _snapshot(),
          result: _result,
          generating: _request != null,
          mediaBusy: _mediaBusy,
          feedback: feedback,
          failure: failure,
        ),
      );
    }
  }

  void selectType(ProjectType type) {
    if (_type == type) return;
    if (_type case final previous?) _projectDrafts[previous] = Map.of(_fields);
    _type = type;
    _fields
      ..clear()
      ..addAll(_projectDrafts[type] ?? {});
    _publish();
  }

  void selectStyle(String? style) {
    _style = _style == style ? null : style;
    if (_style != 'Other') _fields.remove(DesignField.customStyle);
    _publish();
  }

  void change(DesignField field, String text) {
    if (field == DesignField.space && _fields[field] != text) {
      for (final dependent in [
        DesignField.furniture,
        DesignField.zones,
        DesignField.includedSpaces,
      ]) {
        _fields.remove(dependent);
      }
    }
    _fields[field] = text;
    _publish();
  }

  void palette(List<String> colors) {
    _palette = List.unmodifiable(colors);
    _publish();
  }

  void next() {
    final input = _snapshot();
    final valid = switch (_step) {
      DesignStep.type => input.type != null,
      DesignStep.style => true,
      DesignStep.details => input.validDetails,
      _ => true,
    };
    if (!valid) {
      _publish(feedback: DesignFeedback.incomplete);
      return;
    }
    if (_step == DesignStep.images &&
        _images.containsKey(DesignImageRole.reference)) {
      _step = DesignStep.details;
    } else if (_step != DesignStep.details) {
      _step = DesignStep.values[_step.index + 1];
    }
    _publish();
  }

  void skipImages() {
    if (_mediaBusy || _request != null) return;
    _step = _images.containsKey(DesignImageRole.reference)
        ? DesignStep.details
        : DesignStep.style;
    _publish();
  }

  void skipStyle() {
    if (_mediaBusy || _request != null) return;
    _style = null;
    _fields.remove(DesignField.customStyle);
    _step = DesignStep.details;
    _publish();
  }

  void generateOrContinue({String? language}) {
    if (language == 'ar' || language == 'en') _language = language!;
    if (_step == DesignStep.details) {
      generate();
    } else {
      next();
    }
  }

  void back() {
    if (_result != null) {
      _result = null;
    } else if (_step == DesignStep.details &&
        _images.containsKey(DesignImageRole.reference)) {
      _step = DesignStep.images;
    } else if (_step != DesignStep.type) {
      _step = DesignStep.values[_step.index - 1];
    }
    _publish();
  }

  Future<void> pick(DesignImageRole role) async {
    if (_mediaBusy || _request != null) return;
    _mediaBusy = true;
    _publish();
    DesignFeedback? feedback;
    try {
      final bytes = await _media.pickImage();
      if (bytes != null && !isClosed) {
        final image = ImagePayload(bytes);
        if (image.kind == ImageKind.gif) {
          throw const FormatException('Use JPEG, PNG or WebP.');
        }
        _images[role] = image;
      }
    } on FormatException {
      feedback = DesignFeedback.invalidImage;
    } catch (_) {
      feedback = DesignFeedback.mediaError;
    } finally {
      _mediaBusy = false;
      _publish(feedback: feedback);
    }
  }

  void remove(DesignImageRole role) {
    _images.remove(role);
    _requiredSavedImages.remove(role);
    _publish();
  }

  Future<void> generate({String? language}) async {
    if (_request != null || _mediaBusy) return;
    if (!_requiredSavedImages.every(_images.containsKey)) {
      _publish(feedback: DesignFeedback.missingReferences);
      return;
    }
    if (language == 'ar' || language == 'en') _language = language!;
    final token = _request = RequestCancellation();
    _publish();
    try {
      final result = await _repository.generate(_snapshot(), token);
      if (isClosed || !identical(_request, token)) return;
      _request = null;
      _result = result;
      _publish();
    } catch (error) {
      if (isClosed || !identical(_request, token)) return;
      _request = null;
      _publish(
        failure: ErrorHandler.handle(error),
        feedback: error is FormatException ? DesignFeedback.incomplete : null,
      );
    }
  }

  void cancel() {
    final token = _request;
    if (token == null) return;
    _request = null;
    token.cancel();
    _publish(feedback: DesignFeedback.cancelled);
  }

  Future<void> export({bool pdf = false, bool share = false}) async {
    final image = _result?.image;
    if (image == null || _mediaBusy || _request != null) return;
    _mediaBusy = true;
    _publish();
    DesignFeedback? feedback;
    try {
      if (share) {
        await _media.share(image.bytes, image.kind.mime, image.kind.extension);
      } else if (await _media.save(
        image.bytes,
        image.kind.mime,
        pdf ? 'pdf' : image.kind.extension,
        pdf: pdf,
      )) {
        feedback = DesignFeedback.saved;
      }
    } catch (_) {
      feedback = DesignFeedback.mediaError;
    } finally {
      _mediaBusy = false;
      _publish(feedback: feedback);
    }
  }

  @override
  Future<void> close() {
    _request?.cancel();
    return super.close();
  }
}
