import '../../../shared/services/place_source.dart';
import 'symptom_guide.dart';

/// Which language most people read in a state of India.
abstract final class Regions {
  static const _states = {
    ReplyLanguage.telugu: ['andhra', 'telangana'],
    ReplyLanguage.tamil: ['tamil', 'puducherry', 'pondicherry'],
    ReplyLanguage.kannada: ['karnataka'],
    ReplyLanguage.malayalam: ['kerala', 'lakshadweep'],
    ReplyLanguage.marathi: ['maharashtra', 'goa'],
    ReplyLanguage.bengali: ['west bengal', 'tripura'],
    ReplyLanguage.gujarati: ['gujarat', 'dadra', 'daman'],
    ReplyLanguage.punjabi: ['punjab'],
    ReplyLanguage.odia: ['odisha', 'orissa'],
    ReplyLanguage.assamese: ['assam'],
    ReplyLanguage.urdu: ['jammu', 'kashmir'],
    ReplyLanguage.hindi: [
      'uttar pradesh', 'bihar', 'madhya pradesh', 'rajasthan', 'haryana', 'delhi', 'himachal', 'uttarakhand', 'uttaranchal', //
      'jharkhand', 'chhattisgarh', 'chandigarh', 'ladakh', 'andaman',
    ],
    // No single language is read by most people there.
    ReplyLanguage.english: ['arunachal', 'nagaland', 'meghalaya', 'mizoram', 'manipur', 'sikkim'],
  };

  /// Null for a name that is not a state of India.
  static ReplyLanguage? ofState(String? name) {
    final n = name?.toLowerCase();
    if (n == null) return null;
    for (final e in _states.entries) {
      if (e.value.any(n.contains)) return e.key;
    }
    return null;
  }

  /// For when the state's name cannot be looked up, such as without internet:
  /// the language of the nearest of these towns. Less exact near a border.
  static ReplyLanguage? nearest(Spot here) {
    ReplyLanguage? best;
    var least = 250000.0;
    for (final e in _towns.entries) {
      for (final (lat, lng) in e.value) {
        final d = metresBetween(here, Spot(lat, lng));
        if (d < least) (best, least) = (e.key, d);
      }
    }
    return best;
  }

  static const _towns = {
    ReplyLanguage.telugu: [
      (17.39, 78.49),
      (16.51, 80.65),
      (17.69, 83.22),
      (17.00, 81.80),
      (14.44, 79.99),
      (13.63, 79.42),
      (15.83, 78.04),
      (14.68, 77.60),
      (17.97, 79.59),
      (18.67, 78.09),
      (18.30, 83.90),
      (19.67, 78.53),
      (17.25, 80.15),
    ],
    ReplyLanguage.tamil: [(13.08, 80.27), (11.02, 76.96), (9.93, 78.12), (10.79, 78.70), (11.66, 78.15), (8.71, 77.76), (12.92, 79.13), (12.74, 77.83), (11.94, 79.81), (8.18, 77.43)],
    ReplyLanguage.kannada: [
      (12.97, 77.59),
      (12.30, 76.64),
      (15.36, 75.12),
      (12.91, 74.86),
      (15.85, 74.50),
      (17.33, 76.83),
      (15.14, 76.92),
      (13.93, 75.57),
      (16.83, 75.71),
      (14.47, 75.92),
      (17.91, 77.52),
    ],
    ReplyLanguage.malayalam: [(8.52, 76.94), (9.93, 76.27), (11.26, 75.78), (10.53, 76.21), (11.87, 75.37), (10.79, 76.65), (12.50, 74.99)],
    ReplyLanguage.marathi: [
      (19.08, 72.88),
      (18.52, 73.86),
      (21.15, 79.09),
      (20.00, 73.79),
      (19.88, 75.34),
      (17.66, 75.91),
      (16.70, 74.24),
      (20.93, 77.75),
      (19.14, 77.32),
      (21.01, 75.56),
      (15.49, 73.83),
      (19.95, 79.30),
    ],
    ReplyLanguage.bengali: [(22.57, 88.36), (23.52, 87.31), (26.73, 88.40), (25.01, 88.14), (23.23, 87.86), (22.42, 87.32), (26.32, 89.45), (23.83, 91.29)],
    ReplyLanguage.gujarati: [(23.02, 72.57), (21.17, 72.83), (22.31, 73.18), (22.30, 70.80), (21.76, 72.15), (22.47, 70.06), (23.24, 69.67), (20.39, 72.91), (24.17, 72.43)],
    ReplyLanguage.punjabi: [(30.90, 75.86), (31.63, 74.87), (31.33, 75.58), (30.34, 76.39), (30.21, 74.95), (32.27, 75.65)],
    ReplyLanguage.odia: [(20.30, 85.82), (20.46, 85.88), (22.26, 84.85), (19.31, 84.79), (21.47, 83.97), (21.49, 86.93), (18.81, 82.71), (19.91, 83.16)],
    ReplyLanguage.assamese: [(26.14, 91.74), (27.47, 94.91), (26.75, 94.20), (26.63, 92.80), (26.35, 92.68), (24.83, 92.78), (26.48, 90.56)],
    ReplyLanguage.urdu: [(34.08, 74.80), (32.73, 74.86), (33.73, 75.15)],
    ReplyLanguage.hindi: [
      (28.61, 77.21), (26.85, 80.95), (25.32, 82.97), (26.45, 80.33), (27.18, 78.01), (25.44, 81.85), (28.98, 77.71), (28.37, 79.43), (26.76, 83.37), (25.45, 78.57), //
      (25.59, 85.14), (24.80, 85.00), (26.12, 85.39), (25.24, 86.99), (23.34, 85.31), (23.80, 86.43), (22.80, 86.20), (21.25, 81.63), (22.09, 82.15), (19.07, 82.02), //
      (23.26, 77.41), (22.72, 75.86), (23.18, 79.99), (26.22, 78.18), (24.53, 81.30), (26.91, 75.79), (26.24, 73.02), (24.59, 73.71), (25.21, 75.86), (28.02, 73.31), (26.92, 70.91), //
      (29.15, 75.72), (28.46, 77.03), (30.38, 76.78), (30.73, 76.78), (31.10, 77.17), (32.22, 76.32), (30.32, 78.03), (29.58, 79.66), (34.15, 77.58), (11.62, 92.73),
    ],
    ReplyLanguage.english: [(25.58, 91.89), (25.67, 94.11), (24.82, 93.94), (23.73, 92.72), (27.09, 93.61), (27.34, 88.61)],
  };
}
