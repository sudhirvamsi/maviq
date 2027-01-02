import '../assistant_texts.dart';
import '../services/hospital_service.dart';
import '../services/symptom_guide.dart';
import '../widgets/problem_grid.dart';

/// Something the user can do about a message, shown as a button below it.
enum MessageAction { allowLocation, retry }

class AssistantMessage {
  /// What the user said.
  const AssistantMessage.mine(this.text, {this.language = ReplyLanguage.english})
    : fromUser = true, write = null, suggest = null, emergency = false, action = null, hospitals = null, suggestions = const [];

  /// An answer. It gets its words from [inLanguage], and new ones when the
  /// language changes.
  const AssistantMessage(String Function(AssistantTexts texts) this.write, {this.suggest, this.emergency = false, this.action, this.hospitals})
    : fromUser = false, text = '', suggestions = const [], language = ReplyLanguage.english;

  const AssistantMessage._(this.text, this.write, this.suggest, this.fromUser, this.emergency, this.action, this.hospitals, this.suggestions, this.language);

  AssistantMessage inLanguage(ReplyLanguage l) =>
      AssistantMessage._(write?.call(AssistantTexts(l)) ?? ProblemGrid.translate(text, language, l), write, suggest, fromUser, emergency, action, hospitals, suggest?.call(l) ?? const [], l);

  final String Function(AssistantTexts texts)? write;
  final List<String> Function(ReplyLanguage language)? suggest;
  final String text;
  final bool fromUser;

  /// Stands out in red.
  final bool emergency;
  final MessageAction? action;
  final HospitalResult? hospitals;

  /// Things the user may have meant. A tap sends one.
  final List<String> suggestions;

  /// Of the buttons and titles that belong to it.
  final ReplyLanguage language;
}
