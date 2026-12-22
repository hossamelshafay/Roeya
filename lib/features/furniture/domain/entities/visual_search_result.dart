import '../../../../core/errors/failures.dart';
import 'furniture_catalog.dart';

enum VisualSearchIssue { accountUnavailable, modelUnavailable, validation }

final class VisualSearchFailure implements Exception {
  const VisualSearchFailure(
    this.failure, {
    this.issue,
    this.english,
    this.arabic,
  });

  final Failure failure;
  final VisualSearchIssue? issue;
  final String? english, arabic;
}

final class VisualSearchPrediction {
  const VisualSearchPrediction({
    this.id,
    this.english,
    this.arabic,
    this.label,
    this.confidence,
  });

  final String? id, english, arabic, label;
  final double? confidence;
}

final class VisualSearchMatch {
  const VisualSearchMatch(this.product, this.displayPrice);

  final FurnitureProduct product;
  final String displayPrice;
}

final class VisualSearchResult {
  const VisualSearchResult({
    this.predicted,
    this.alternatives = const [],
    this.activeClass,
    this.matches = const [],
    this.hasMore = false,
    this.lowConfidence = false,
  });

  final VisualSearchPrediction? predicted;
  final List<VisualSearchPrediction> alternatives;
  final String? activeClass;
  final List<VisualSearchMatch> matches;
  final bool hasMore, lowConfidence;

  VisualSearchResult after(VisualSearchResult previous) => VisualSearchResult(
    predicted: predicted,
    alternatives: alternatives,
    activeClass: activeClass,
    matches: List.unmodifiable([...previous.matches, ...matches]),
    hasMore: hasMore,
    lowConfidence: lowConfidence,
  );
}
