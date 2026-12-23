import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

class _HarmonyLogoPreset {
  const _HarmonyLogoPreset({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.topColor,
    required this.bottomColor,
  });

  final String id;
  final String name;
  final String subtitle;
  final Color topColor;
  final Color bottomColor;
}

const _harmonyLogoPresets = <_HarmonyLogoPreset>[
  _HarmonyLogoPreset(
    id: 'apricot_pink',
    name: '晚霞桃杏',
    subtitle: '默认 · 柔和粉杏',
    topColor: Color(0xFFF29AB0),
    bottomColor: Color(0xFFF6C88C),
  ),
  _HarmonyLogoPreset(
    id: 'mist_blue',
    name: '雾海晴蓝',
    subtitle: '低饱和冷调蓝灰',
    topColor: Color(0xFF8FB8DE),
    bottomColor: Color(0xFFBFD7EC),
  ),
  _HarmonyLogoPreset(
    id: 'sage_green',
    name: '青苔灰绿',
    subtitle: '舒缓自然鼠尾草色',
    topColor: Color(0xFF8EB8A8),
    bottomColor: Color(0xFFC4DEC9),
  ),
  _HarmonyLogoPreset(
    id: 'lavender_gray',
    name: '暮云浅紫',
    subtitle: '柔和紫灰中性渐变',
    topColor: Color(0xFFB5A8D6),
    bottomColor: Color(0xFFDACFE8),
  ),
  _HarmonyLogoPreset(
    id: 'warm_sand',
    name: '暖沙米金',
    subtitle: '温润纸感暖调',
    topColor: Color(0xFFD6B99B),
    bottomColor: Color(0xFFEFE0C9),
  ),
];

class HarmonyHonorView extends StatefulWidget {
  const HarmonyHonorView({super.key});

  @override
  State<HarmonyHonorView> createState() => _HarmonyHonorViewState();
}

class _HarmonyHonorViewState extends State<HarmonyHonorView>
    with WidgetsBindingObserver {
  static const _channel = MethodChannel('com.harmony.proxy/honor');

  String _activePresetId = 'apricot_pink';
  bool _isHonor = false;
  bool _ignoringBattery = false;
  String? _statusHint;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshStatus();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshStatus();
    }
  }

  Future<void> _refreshStatus() async {
    try {
      final preset = await _channel.invokeMethod<String>('getIconPreset');
      final honor = await _channel.invokeMethod<bool>('isHonorDevice');
      final ignoring = await _channel.invokeMethod<bool>(
        'isIgnoringBatteryOptimizations',
      );
      if (!mounted) return;
      setState(() {
        if (preset != null && preset.isNotEmpty) {
          _activePresetId = preset;
        }
        _isHonor = honor ?? false;
        _ignoringBattery = ignoring ?? false;
      });
    } catch (_) {
      // 非 Android 或通道未就绪时保持默认状态
    }
  }

  Future<void> _switchIcon(_HarmonyLogoPreset preset) async {
    try {
      final ok = await _channel.invokeMethod<bool>('switchIcon', {
        'presetId': preset.id,
      });
      if (!mounted) return;
      setState(() {
        if (ok == true) {
          _activePresetId = preset.id;
          _statusHint = '已切换为「${preset.name}」，返回桌面几秒后自动刷新图标';
        } else {
          _statusHint = '图标切换失败，请重试';
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _statusHint = '当前设备暂不支持动态图标切换';
      });
    }
  }

  Future<void> _openAutoStart() async {
    try {
      await _channel.invokeMethod<bool>('openAutoStartSettings');
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _statusHint = '请手动前往：设置 > 应用 > 应用启动管理';
      });
    }
  }

  Future<void> _requestIgnoreBattery() async {
    try {
      await _channel.invokeMethod<bool>('requestIgnoreBatteryOptimization');
      await _refreshStatus();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _statusHint = '请手动前往：设置 > 电池 > 忽略电池优化';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return BaseScaffold(
      title: '桌面图标与荣耀保活',
      body: SectionsView(
        children: [
          if (_statusHint != null)
            generateSection(
              items: [
                ListItem(
                  title: Text(_statusHint!),
                  onTap: () => setState(() => _statusHint = null),
                ),
              ],
            ),
          generateSection(
            title: '桌面图标（5 套主题色 Logo）',
            items: _harmonyLogoPresets.map((preset) {
              final selected = preset.id == _activePresetId;
              return ListItem(
                leading: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFFFF),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: selected
                          ? preset.topColor
                          : const Color(0x22000000),
                      width: selected ? 1.8 : 0.8,
                    ),
                  ),
                  child: Center(
                    child: Container(
                      width: 18,
                      height: 22,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [preset.topColor, preset.bottomColor],
                        ),
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(10),
                          bottom: Radius.circular(6),
                        ),
                      ),
                    ),
                  ),
                ),
                title: Text(preset.name),
                subtitle: Text(
                  selected ? '${preset.subtitle} · 使用中' : preset.subtitle,
                ),
                onTap: () => _switchIcon(preset),
              );
            }),
          ),
          generateSection(
            title: '荣耀 MagicOS 后台保活',
            items: [
              ListItem(
                title: Text(
                  _ignoringBattery
                      ? '电池优化已忽略（保活已就绪）'
                      : '未忽略电池优化（建议开启）',
                ),
                subtitle: Text(
                  _isHonor
                      ? '已检测到荣耀设备 · 推荐同时关闭自动管理并允许后台活动'
                      : '通用 Android 兼容模式 · 建议加入电池白名单防止熄屏断流',
                ),
                onTap: _refreshStatus,
              ),
              ListItem(
                title: const Text('打开应用启动管理'),
                subtitle: const Text('关闭「自动管理」，开启「允许自启动」「允许后台活动」'),
                onTap: _openAutoStart,
              ),
              ListItem(
                title: Text(
                  _ignoringBattery ? '重新检查电池优化状态' : '一键请求忽略电池优化',
                ),
                subtitle: const Text('允许 Harmony 在后台持续保持 VPN 连接'),
                onTap: _requestIgnoreBattery,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
