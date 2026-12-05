/// App-wide constants: Firestore names, roles, dropdown options, quotes.
class AppConstants {
  static const String appName = 'PG Finder';

  // Roles
  static const String roleUser = 'user';
  static const String roleOwner = 'owner';

  // Firestore collections
  static const String usersCollection = 'users';
  static const String pgsCollection = 'pgs';
  static const String favouritesSub = 'favourites';
  static const String reviewsSub = 'reviews';

  // Firebase Cloud Messaging topic (all registered users subscribe)
  static const String fcmTopic = 'all_users';

  // Notification channels
  static const String newPgChannelId = 'new_pg_channel';
  static const String newPgChannelName = 'New PG alerts';
  static const String quoteChannelId = 'daily_quote_channel';
  static const String quoteChannelName = 'Daily motivation';

  // Daily quote notification time (24h clock) = 8:00 AM
  static const int quoteHour = 8;
  static const int quoteMinute = 0;

  // Form options
  static const List<String> genders = ['Male', 'Female', 'Other'];
  static const List<String> occupations = ['Studying', 'Employee'];
  static const List<String> studyYears = [
    '1st Year',
    '2nd Year',
    '3rd Year',
    '4th Year',
    '5th Year',
    'Other',
  ];

  static const List<String> pgGenderTypes = ['Boys', 'Girls', 'Unisex'];
  static const List<int> sharingOptions = [1, 2, 3, 4];
  static const List<String> roomTypes = ['AC', 'Non-AC'];
  static const List<String> foodOptions = ['With Food', 'Without Food'];

  static const List<String> features = [
    'Washing Machine',
    'Wi-Fi',
    'Parking',
    'CCTV',
    'Geyser',
    'Power Backup',
    'Housekeeping',
    'Study Table',
  ];

  // Rent filter limits (in rupees)
  static const double rentFilterMin = 1000;
  static const double rentFilterMax = 30000;
}

/// Built-in motivational quotes. One is picked per day (same for everyone).
const List<String> kQuotes = [
  'Small steps every day lead to big results.',
  'Your future is created by what you do today.',
  'Believe you can, and you are halfway there.',
  'Dream big. Start small. Begin today.',
  'Discipline is the bridge between goals and success.',
  'Do something today that your future self will thank you for.',
  'Hard work beats talent when talent does not work hard.',
  'Every expert was once a beginner.',
  'Stay focused. Progress is progress, however slow.',
  'The best time to start was yesterday. The next best time is now.',
  'Success is the sum of small efforts repeated daily.',
  'Do not watch the clock. Do what it does: keep going.',
  'A good home gives you the energy to chase big goals.',
  'Push yourself, because no one else is going to do it for you.',
  'Great things never come from comfort zones.',
  'Work hard in silence and let success make the noise.',
  'You are stronger than you think.',
  'Make today so good that tomorrow gets jealous.',
  'Failure is only the first attempt at learning.',
  'Be patient with yourself. Growth takes time.',
  'Wake up with determination, go to bed with satisfaction.',
  'Opportunities are created by those who prepare.',
  'Your only limit is the effort you are willing to give.',
  'Start where you are. Use what you have. Do what you can.',
  'Consistency turns ordinary days into extraordinary results.',
  'Courage is taking the next step even when you are afraid.',
  'Keep going. You are closer than you were yesterday.',
  'Turn your wish into a plan, and your plan into action.',
  'Every day is a fresh chance to become better.',
  'Focus on the journey, not just the destination.',
  'Good things come to those who work for them.',
];