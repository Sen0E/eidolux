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

  // 不含场景元素的角色素材，适合嵌入页面内的状态区与操作区。
  static const catOnlySad = 'assets/蓝猫/仅小猫/伤心.png';
  static const catOnlyHappy = 'assets/蓝猫/仅小猫/开心.png';
  static const catOnlyIdle = 'assets/蓝猫/仅小猫/待机.png';
  static const catOnlyThinking = 'assets/蓝猫/仅小猫/思考.png';
  static const catOnlySurprised = 'assets/蓝猫/仅小猫/惊讶.png';
  static const catOnlyExpecting = 'assets/蓝猫/仅小猫/期待.png';
  static const catOnlySleeping = 'assets/蓝猫/仅小猫/睡觉.png';
  static const catOnlyApplauding = 'assets/蓝猫/仅小猫/鼓掌.png';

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
