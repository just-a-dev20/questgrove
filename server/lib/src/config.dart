import 'dart:io';

class Config {
  const Config({
    this.port = 8080,
    this.databasePath = 'data/grove.db',
    this.trustProxy = false,
    this.allowSignup = true,
    this.leagueBots = true,
    this.openRouterKey,
    this.openRouterModel = 'anthropic/claude-haiku-5.5',
    this.openRouterUrl = 'https://openrouter.ai/api/v1/chat/completions',
    this.aiPerUserPerDay = 40,
    this.aiTotalPerDay = 1000,
    this.smtpHost,
    this.smtpPort = 587,
    this.smtpUser,
    this.smtpPassword,
    this.mailFrom,
  });

  final int port;
  final String databasePath;
  final bool trustProxy;
  final bool allowSignup;
  final bool leagueBots;
  final String? openRouterKey;
  final String openRouterModel;
  final String openRouterUrl;
  final int aiPerUserPerDay;
  final int aiTotalPerDay;
  final String? smtpHost;
  final int smtpPort;
  final String? smtpUser;
  final String? smtpPassword;
  final String? mailFrom;

  bool get mailEnabled => smtpHost != null && mailFrom != null;

  factory Config.fromEnvironment([Map<String, String>? env]) {
    final e = env ?? Platform.environment;
    String? text(String k) {
      final v = e[k]?.trim();
      return v == null || v.isEmpty ? null : v;
    }

    int number(String k, int fallback) {
      final v = text(k);
      if (v == null) return fallback;
      return int.tryParse(v) ??
          (throw FormatException('$k must be a whole number'));
    }

    bool flag(String k, bool fallback) => switch (text(k)?.toLowerCase()) {
      null => fallback,
      'true' || '1' || 'yes' => true,
      'false' || '0' || 'no' => false,
      _ => throw FormatException('$k must be true or false'),
    };

    const d = Config();
    return Config(
      port: number('PORT', d.port),
      databasePath: text('DATABASE_PATH') ?? d.databasePath,
      trustProxy: flag('TRUST_PROXY', d.trustProxy),
      allowSignup: flag('ALLOW_SIGNUP', d.allowSignup),
      leagueBots: flag('LEAGUE_BOTS', d.leagueBots),
      openRouterKey: text('OPENROUTER_API_KEY'),
      openRouterModel: text('OPENROUTER_MODEL') ?? d.openRouterModel,
      openRouterUrl: text('OPENROUTER_URL') ?? d.openRouterUrl,
      aiPerUserPerDay: number('AI_PER_USER_PER_DAY', d.aiPerUserPerDay),
      aiTotalPerDay: number('AI_TOTAL_PER_DAY', d.aiTotalPerDay),
      smtpHost: text('SMTP_HOST'),
      smtpPort: number('SMTP_PORT', d.smtpPort),
      smtpUser: text('SMTP_USER'),
      smtpPassword: text('SMTP_PASSWORD'),
      mailFrom: text('MAIL_FROM'),
    );
  }
}
