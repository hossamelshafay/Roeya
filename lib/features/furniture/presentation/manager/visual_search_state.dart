part of 'visual_search_cubit.dart';

final class VisualSearchState extends Equatable {
  const VisualSearchState({
    this.bytes,
    this.mime = 'image/jpeg',
    this.data,
    this.busy = false,
    this.selectedClass,
    this.failure,
    this.issue,
    this.english,
    this.arabic,
  });

  final Uint8List? bytes;
  final String mime;
  final VisualSearchResult? data;
  final bool busy;
  final String? selectedClass;
  final Failure? failure;
  final VisualSearchIssue? issue;
  final String? english, arabic;

  VisualSearchState withResult({
    VisualSearchResult? data,
    bool busy = false,
    String? selectedClass,
    Failure? failure,
    VisualSearchIssue? issue,
    String? english,
    String? arabic,
  }) => VisualSearchState(
    bytes: bytes,
    mime: mime,
    data: data ?? this.data,
    busy: busy,
    selectedClass: selectedClass ?? this.selectedClass,
    failure: failure,
    issue: issue,
    english: english,
    arabic: arabic,
  );

  @override
  List<Object?> get props => [
    bytes,
    mime,
    data,
    busy,
    selectedClass,
    failure,
    issue,
    english,
    arabic,
  ];
}
