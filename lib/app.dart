/// Root Flutter application wiring dependency injection for Little Wing Studio.
library;

import 'package:material_ui/material_ui.dart';

import 'data/repositories/little_wing_repository.dart';
import 'data/services/guitar_synth_service.dart';
import 'data/services/video_bridge_service.dart';
import 'ui/core/theme/studio_theme.dart';
import 'ui/features/lesson_studio/view_models/lesson_studio_view_model.dart';
import 'ui/features/lesson_studio/views/lesson_studio_screen.dart';

class LittleWingStudioApp extends StatefulWidget {
  const LittleWingStudioApp({super.key, this.viewModel});

  /// Optional injected ViewModel for widget testing.
  final LessonStudioViewModel? viewModel;

  @override
  State<LittleWingStudioApp> createState() => _LittleWingStudioAppState();
}

class _LittleWingStudioAppState extends State<LittleWingStudioApp> {
  late final LessonStudioViewModel _viewModel;
  late final bool _ownsViewModel;

  @override
  void initState() {
    super.initState();
    if (widget.viewModel != null) {
      _viewModel = widget.viewModel!;
      _ownsViewModel = false;
    } else {
      _ownsViewModel = true;
      _viewModel = LessonStudioViewModel(
        repository: const LittleWingRepository(),
        videoBridge: createVideoBridgeService(),
        synthService: createGuitarSynthService(),
      );
    }
  }

  @override
  void dispose() {
    if (_ownsViewModel) {
      _viewModel.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Little Wing Studio • Jimi Hendrix Live Masterclass',
      debugShowCheckedModeBanner: false,
      theme: StudioTheme.darkTheme(),
      home: LessonStudioScreen(viewModel: _viewModel),
    );
  }
}
