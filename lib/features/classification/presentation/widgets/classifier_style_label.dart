import '../../../../core/localization/app_localizations.dart';
import '../../domain/entities/style_prediction.dart';

String classifierStyleLabel(AppLocalizations strings, InteriorStyle style) =>
    switch (style) {
      InteriorStyle.traditional => strings.classifiedTraditional,
      InteriorStyle.transitional => strings.classifiedTransitional,
      InteriorStyle.scandinavian => strings.classifiedScandinavian,
      InteriorStyle.modern => strings.classifiedModern,
      InteriorStyle.industrial => strings.classifiedIndustrial,
      InteriorStyle.coastal => strings.classifiedCoastal,
      InteriorStyle.contemporary => strings.classifiedContemporary,
      InteriorStyle.mediterranean => strings.classifiedMediterranean,
    };
