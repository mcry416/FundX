/// App 皮肤 / 外观
enum AppSkin {
  classic('classic', '经典', '当前蓝调材质风'),
  tech('tech', '科技风', '冷青数字仪表盘'),
  cyberpunk('cyberpunk', '赛博朋克', '霓虹暗调赛博感');

  const AppSkin(this.id, this.label, this.subtitle);

  final String id;
  final String label;
  final String subtitle;

  static AppSkin fromId(String? raw) {
    for (final s in AppSkin.values) {
      if (s.id == raw) return s;
    }
    return AppSkin.classic;
  }

  /// 赛博朋克以暗色为完整体验
  bool get forceDark => this == AppSkin.cyberpunk;
}
