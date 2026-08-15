abstract final class AppAssets {
  static const homeBackground = 'assets/optimized/backgrounds/home.png';
  static const scoresBackground = 'assets/optimized/backgrounds/scores.png';
  static const practiceBackground = 'assets/optimized/backgrounds/practice.png';
  static const connectionBackground =
      'assets/optimized/backgrounds/connection.png';
  static const companionBackground =
      'assets/optimized/backgrounds/companion.png';
  static const profileBackground = 'assets/optimized/backgrounds/profile.png';

  static const catResting = 'assets/蓝猫/小猫休息.png';
  static const catSad = 'assets/蓝猫/小猫哭泣2.png';
  static const catHappy = 'assets/蓝猫/小猫开心.png';
  static const catIdle = 'assets/蓝猫/小猫待机.png';
  static const catThinking = 'assets/蓝猫/小猫思考.png';
  static const catSurprised = 'assets/蓝猫/小猫惊讶2.png';
  static const catSleeping = 'assets/蓝猫/小猫睡觉.png';
  static const catApplauding = 'assets/蓝猫/小猫鼓掌.png';
  static const catCheering = 'assets/蓝猫/小猫鼓掌2.png';

  static const _navigationNames = ['首页', '曲库', '练习', '陪伴', '我的'];

  static String backgroundForTab(int index) => switch (index) {
    0 => homeBackground,
    1 => scoresBackground,
    2 => practiceBackground,
    3 => companionBackground,
    _ => profileBackground,
  };

  static String navigationIcon(int index, {required bool selected}) {
    final safeIndex = index.clamp(0, _navigationNames.length - 1);
    final state = selected ? '选中' : '未选中';
    return 'assets/导航栏/$state/${_navigationNames[safeIndex]}.png';
  }
}
