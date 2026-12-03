// lib/features/estate/view/screens/upload_screen.dart
//
// رفع وسائط العقار بعد إضافته — شاشة واحدة واضحة بدل التبويبات:
//   ١ صور العقار (مطلوبة: صورة واحدة على الأقل)
//   ٢ صور المخطط (اختياري)
//   ٣ فيديو العقار (اختياري)
//   ٤ فيديو جوي / درون (اختياري)
// الرفع يبدأ تلقائيًا بعد الاختيار، ثم "إنهاء".
//
// نفس الـ API السابقة بدون تغيير في السيرفر:
//   GET    /api/v1/estate/etch-existing-images/{id}     → image_data
//   POST   /api/v1/estate/upload-images/{id}            images[]
//   DELETE /api/v1/estate/delete-image/{id}/{name}
//   GET    /api/v1/estate/etch-existing-planned/{id}    → image_data
//   POST   /api/v1/estate/upload-planned/{id}           planned[]
//   DELETE /api/v1/estate/delete-planned/{id}/{name}
//   POST   /api/v1/estate/upload-video                  id + video
//   POST   /api/v1/estate/upload-sky-view               id + video

import 'dart:convert';
import 'dart:io';

import 'package:abaad_flutter/core/routes/route_helper.dart';
import 'package:abaad_flutter/features/profile/controller/user_controller.dart';
import 'package:abaad_flutter/shared/controllers/splash_controller.dart';
import 'package:abaad_flutter/shared/utils/app_constants.dart';
import 'package:abaad_flutter/shared/widgets/custom_snackbar.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';

const String _font = 'IBMPlexSansArabic';
const Color _brand = Color(0xFF2E6DA4);
const Color _navy = Color(0xFF1A3C5E);
const Color _green = Color(0xFF0E9F6E);
const Color _danger = Color(0xFFE5484D);

TextStyle _ts(double size, {FontWeight weight = FontWeight.w500, Color? color, double height = 1.45}) =>
    TextStyle(fontFamily: _font, fontSize: size, fontWeight: weight, color: color, height: height);

enum _VideoState { empty, uploading, done, failed }

class _VideoSlot {
  _VideoState state = _VideoState.empty;
  String? fileName;
  int? sizeBytes;
  VideoPlayerController? preview;

  void dispose() => preview?.dispose();
}

class UploadScreen extends StatefulWidget {
  final int estateId;
  const UploadScreen({super.key, required this.estateId});

  @override
  State<UploadScreen> createState() => _UploadScreenState();
}

class _UploadScreenState extends State<UploadScreen> {
  List<String> _images = [];
  List<String> _planned = [];
  bool _loadingImages = true;
  bool _loadingPlanned = true;
  int _uploadingImages = 0;
  int _uploadingPlanned = 0;
  final Set<String> _deleting = {};

  final _VideoSlot _video = _VideoSlot();
  final _VideoSlot _sky = _VideoSlot();

  bool get _dark => Get.isDarkMode;
  Color get _canvas => _dark ? const Color(0xFF121212) : const Color(0xFFF4F6F9);
  Color get _surface => _dark ? const Color(0xFF1E1E2C) : Colors.white;
  Color get _text => _dark ? Colors.white : const Color(0xFF1B2433);
  Color get _sub => _dark ? Colors.white60 : const Color(0xFF6B7280);
  Color get _line => _dark ? Colors.white12 : const Color(0xFFE3E8EF);

  bool get _busy =>
      _uploadingImages > 0 ||
          _uploadingPlanned > 0 ||
          _video.state == _VideoState.uploading ||
          _sky.state == _VideoState.uploading;

  bool get _canFinish => _images.isNotEmpty && !_busy;

  String get _base => AppConstants.BASE_URL;
  String get _imageBase => Get.find<SplashController>().configModel?.baseUrls?.estateImageUrl ?? '';

  @override
  void initState() {
    super.initState();
    _fetchImages();
    _fetchPlanned();
  }

  @override
  void dispose() {
    _video.dispose();
    _sky.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------
  // الصور
  // ---------------------------------------------------------------------

  Future<List<String>> _fetchList(String path) async {
    try {
      final res = await http.get(Uri.parse('$_base/api/v1/estate/$path/${widget.estateId}'));
      if (res.statusCode == 200) {
        final data = json.decode(res.body);
        if (data is Map && data['image_data'] is List) {
          return List<String>.from((data['image_data'] as List).map((e) => '$e'));
        }
      }
    } catch (_) {}
    return [];
  }

  Future<void> _fetchImages() async {
    final list = await _fetchList('etch-existing-images');
    if (!mounted) return;
    setState(() {
      _images = list;
      _loadingImages = false;
    });
  }

  Future<void> _fetchPlanned() async {
    final list = await _fetchList('etch-existing-planned');
    if (!mounted) return;
    setState(() {
      _planned = list;
      _loadingPlanned = false;
    });
  }

  /// يختار الصور ويرفعها مباشرة.
  Future<void> _pickAndUpload({required bool planned}) async {
    final List<XFile> picked = await ImagePicker().pickMultiImage(imageQuality: 85, maxWidth: 2400);
    if (picked.isEmpty || !mounted) return;

    setState(() => planned ? _uploadingPlanned = picked.length : _uploadingImages = picked.length);
    try {
      final req = http.MultipartRequest(
        'POST',
        Uri.parse('$_base/api/v1/estate/${planned ? 'upload-planned' : 'upload-images'}/${widget.estateId}'),
      );
      for (final f in picked) {
        req.files.add(http.MultipartFile.fromBytes(
          planned ? 'planned[]' : 'images[]',
          await f.readAsBytes(),
          filename: f.name,
        ));
      }
      final res = await req.send();
      if (res.statusCode == 200) {
        showCustomSnackBar(
          'media_images_uploaded'.trParams({'count': '${picked.length}'}),
          isError: false,
        );
        Get.find<UserController>().getEstateByUser(1, false, widget.estateId);
        planned ? await _fetchPlanned() : await _fetchImages();
      } else {
        showCustomSnackBar('media_upload_failed'.tr);
      }
    } catch (_) {
      showCustomSnackBar('media_upload_failed'.tr);
    } finally {
      if (mounted) setState(() => planned ? _uploadingPlanned = 0 : _uploadingImages = 0);
    }
  }

  Future<void> _delete(String name, {required bool planned}) async {
    final ok = await _confirm('media_delete_title'.tr, 'media_delete_desc'.tr, 'media_delete'.tr, danger: true);
    if (ok != true) return;
    setState(() => _deleting.add(name));
    try {
      final res = await http.delete(Uri.parse(
          '$_base/api/v1/estate/${planned ? 'delete-planned' : 'delete-image'}/${widget.estateId}/$name'));
      if (res.statusCode == 200 && mounted) {
        setState(() => planned ? _planned.remove(name) : _images.remove(name));
      } else {
        showCustomSnackBar('media_delete_failed'.tr);
      }
    } catch (_) {
      showCustomSnackBar('media_delete_failed'.tr);
    } finally {
      if (mounted) setState(() => _deleting.remove(name));
    }
  }

  // ---------------------------------------------------------------------
  // الفيديو
  // ---------------------------------------------------------------------

  Future<void> _pickAndUploadVideo({required bool sky}) async {
    final slot = sky ? _sky : _video;
    final result = await FilePicker.platform.pickFiles(type: FileType.video);
    final path = result?.files.single.path;
    if (path == null || !mounted) return;

    slot.preview?.dispose();
    slot.preview = VideoPlayerController.file(File(path))
      ..initialize().then((_) {
        if (mounted) setState(() {});
      });
    setState(() {
      slot.fileName = result!.files.single.name;
      slot.sizeBytes = result.files.single.size;
      slot.state = _VideoState.uploading;
    });

    try {
      final req = http.MultipartRequest(
        'POST',
        Uri.parse('$_base/api/v1/estate/${sky ? 'upload-sky-view' : 'upload-video'}'),
      );
      req.fields['id'] = '${widget.estateId}';
      req.files.add(await http.MultipartFile.fromPath('video', path));
      final res = await req.send();
      await res.stream.drain();
      if (!mounted) return;
      setState(() => slot.state = res.statusCode == 200 ? _VideoState.done : _VideoState.failed);
      showCustomSnackBar(
        res.statusCode == 200 ? 'media_video_uploaded'.tr : 'media_upload_failed'.tr,
        isError: res.statusCode != 200,
      );
    } catch (_) {
      if (mounted) setState(() => slot.state = _VideoState.failed);
      showCustomSnackBar('media_upload_failed'.tr);
    }
  }

  // ---------------------------------------------------------------------
  // الإنهاء
  // ---------------------------------------------------------------------

  void _goToProfile() {
    final user = Get.find<UserController>();
    final id = user.userInfoModel?.id ?? 0;
    user.getUserInfoByID(id);
    Get.offAllNamed(RouteHelper.getProfileAgentRoute(id, 1));
  }

  Future<void> _finish() async {
    if (_busy) {
      showCustomSnackBar('media_wait_upload'.tr);
      return;
    }
    if (_images.isEmpty) {
      showCustomSnackBar('media_need_one_image'.tr);
      return;
    }
    _goToProfile();
  }

  Future<void> _skip() async {
    if (_busy) {
      showCustomSnackBar('media_wait_upload'.tr);
      return;
    }
    final ok = await _confirm('media_skip_title'.tr, 'media_skip_desc'.tr, 'media_skip_confirm'.tr);
    if (ok == true) _goToProfile();
  }

  Future<bool?> _confirm(String title, String body, String action, {bool danger = false}) {
    return Get.dialog<bool>(AlertDialog(
      backgroundColor: _surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      title: Text(title, style: _ts(16.5, weight: FontWeight.w700, color: _text, height: 1.3)),
      content: Text(body, style: _ts(13.5, color: _sub, height: 1.7)),
      actions: [
        TextButton(
          onPressed: () => Get.back(result: false),
          child: Text('media_cancel'.tr, style: _ts(14, weight: FontWeight.w600, color: _brand)),
        ),
        TextButton(
          onPressed: () => Get.back(result: true),
          child: Text(action, style: _ts(14, weight: FontWeight.w700, color: danger ? _danger : _navy)),
        ),
      ],
    ));
  }

  // ---------------------------------------------------------------------
  // البناء
  // ---------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _skip();
      },
      child: Scaffold(
        backgroundColor: _canvas,
        body: Column(
          children: [
            _header(context),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                physics: const BouncingScrollPhysics(),
                children: [
                  _howItWorks(),
                  const SizedBox(height: 14),
                  _section(
                    step: 1,
                    icon: Icons.photo_library_rounded,
                    title: 'media_images_title'.tr,
                    subtitle: 'media_images_desc'.tr,
                    required: true,
                    done: _images.isNotEmpty,
                    count: _images.length,
                    child: _imageGrid(
                      items: _images,
                      loading: _loadingImages,
                      uploading: _uploadingImages,
                      planned: false,
                    ),
                  ),
                  const SizedBox(height: 14),
                  _section(
                    step: 2,
                    icon: Icons.architecture_rounded,
                    title: 'media_planned_title'.tr,
                    subtitle: 'media_planned_desc'.tr,
                    done: _planned.isNotEmpty,
                    count: _planned.length,
                    child: _imageGrid(
                      items: _planned,
                      loading: _loadingPlanned,
                      uploading: _uploadingPlanned,
                      planned: true,
                    ),
                  ),
                  const SizedBox(height: 14),
                  _section(
                    step: 3,
                    icon: Icons.videocam_rounded,
                    title: 'media_video_title'.tr,
                    subtitle: 'media_video_desc'.tr,
                    done: _video.state == _VideoState.done,
                    child: _videoBox(_video, sky: false),
                  ),
                  const SizedBox(height: 14),
                  _section(
                    step: 4,
                    icon: Icons.flight_rounded,
                    title: 'media_sky_title'.tr,
                    subtitle: 'media_sky_desc'.tr,
                    done: _sky.state == _VideoState.done,
                    child: _videoBox(_sky, sky: true),
                  ),
                ],
              ),
            ),
            _bottomBar(),
          ],
        ),
      ),
    );
  }

  Widget _header(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return Container(
      padding: EdgeInsets.fromLTRB(16, top + 10, 8, 20),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [_brand, _navy],
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.check_circle_rounded, size: 15, color: Colors.white),
                  const SizedBox(width: 5),
                  Text('media_estate_added'.tr, style: _ts(12, weight: FontWeight.w600, color: Colors.white, height: 1.2)),
                ]),
              ),
              const Spacer(),
              Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: _skip,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Text('media_skip'.tr, style: _ts(13, weight: FontWeight.w700, color: _navy, height: 1.2)),
                      const SizedBox(width: 4),
                      const Icon(Icons.arrow_back_rounded, size: 16, color: _navy),
                    ]),
                  ),
                ),
              ),
              const SizedBox(width: 8),
            ],
          ),
          const SizedBox(height: 10),
          Text('media_title'.tr, style: _ts(21, weight: FontWeight.w700, color: Colors.white, height: 1.3)),
          const SizedBox(height: 4),
          Text('media_subtitle'.tr, style: _ts(13, color: Colors.white.withValues(alpha: 0.85), height: 1.6)),
        ],
      ),
    );
  }

  /// شرح الطريقة في ثلاث خطوات.
  Widget _howItWorks() {
    Widget step(String n, String text, IconData icon) => Expanded(
      child: Column(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(color: _brand.withValues(alpha: 0.1), shape: BoxShape.circle),
            child: Icon(icon, size: 19, color: _brand),
          ),
          const SizedBox(height: 6),
          Text(n, style: _ts(11, weight: FontWeight.w700, color: _brand, height: 1.1)),
          const SizedBox(height: 2),
          Text(text,
              textAlign: TextAlign.center,
              style: _ts(12, weight: FontWeight.w600, color: _text, height: 1.35)),
        ],
      ),
    );
    Widget arrow() => Padding(
      padding: const EdgeInsets.only(bottom: 30),
      child: Icon(Icons.arrow_back_rounded, size: 16, color: _sub.withValues(alpha: 0.6)),
    );
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 14, 10, 12),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _line),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          step('media_how_1_n'.tr, 'media_how_1'.tr, Icons.touch_app_rounded),
          arrow(),
          step('media_how_2_n'.tr, 'media_how_2'.tr, Icons.cloud_upload_rounded),
          arrow(),
          step('media_how_3_n'.tr, 'media_how_3'.tr, Icons.task_alt_rounded),
        ],
      ),
    );
  }

  Widget _section({
    required int step,
    required IconData icon,
    required String title,
    required String subtitle,
    required Widget child,
    bool required = false,
    bool done = false,
    int? count,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: done ? _green.withValues(alpha: 0.4) : _line),
        boxShadow: [
          if (!_dark) BoxShadow(color: _navy.withValues(alpha: 0.05), blurRadius: 16, offset: const Offset(0, 6)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: done ? _green : _brand.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(done ? Icons.check_rounded : icon, color: done ? Colors.white : _brand, size: 21),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Flexible(child: Text(title, style: _ts(15.5, weight: FontWeight.w700, color: _text, height: 1.3))),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
                        decoration: BoxDecoration(
                          color: required ? _danger.withValues(alpha: 0.1) : _sub.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          (required ? 'media_required' : 'media_optional').tr,
                          style: _ts(10.5, weight: FontWeight.w700, color: required ? _danger : _sub, height: 1.5),
                        ),
                      ),
                    ]),
                    Text(subtitle, style: _ts(12, color: _sub, height: 1.45)),
                  ],
                ),
              ),
              if (count != null && count > 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                  decoration: BoxDecoration(color: _green.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
                  child: Text('$count', style: _ts(12, weight: FontWeight.w700, color: _green, height: 1.3)),
                ),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  Widget _imageGrid({
    required List<String> items,
    required bool loading,
    required int uploading,
    required bool planned,
  }) {
    if (loading) {
      return const SizedBox(
        height: 90,
        child: Center(child: CircularProgressIndicator(strokeWidth: 2, color: _brand)),
      );
    }
    final tiles = <Widget>[
      _addTile(
        label: (planned ? 'media_add_planned' : 'media_add_images').tr,
        onTap: uploading > 0 ? null : () => _pickAndUpload(planned: planned),
      ),
      for (int i = 0; i < uploading; i++) _uploadingTile(i == 0 ? uploading : null),
      for (final name in items) _imageTile(name, planned: planned),
    ];
    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      children: tiles,
    );
  }

  Widget _addTile({required String label, VoidCallback? onTap}) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: CustomPaint(
        painter: _DashedRRect(color: _brand.withValues(alpha: 0.55)),
        child: Container(
          decoration: BoxDecoration(
            color: _brand.withValues(alpha: _dark ? 0.1 : 0.05),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.add_photo_alternate_rounded, color: _brand, size: 28),
              const SizedBox(height: 4),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(label,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    style: _ts(11.5, weight: FontWeight.w700, color: _brand, height: 1.25)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _uploadingTile(int? total) {
    return Container(
      decoration: BoxDecoration(
        color: _dark ? Colors.white10 : const Color(0xFFEFF3F8),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.2, color: _brand)),
          if (total != null) ...[
            const SizedBox(height: 6),
            Text('media_uploading_n'.trParams({'count': '$total'}),
                textAlign: TextAlign.center, style: _ts(10.5, weight: FontWeight.w600, color: _sub, height: 1.2)),
          ],
        ],
      ),
    );
  }

  Widget _imageTile(String name, {required bool planned}) {
    final deleting = _deleting.contains(name);
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.network(
            '$_imageBase/${Uri.encodeComponent(name)}',
            fit: BoxFit.cover,
            loadingBuilder: (_, child, p) =>
            p == null ? child : Container(color: _dark ? Colors.white10 : const Color(0xFFEFF3F8)),
            errorBuilder: (_, __, ___) => Container(
              color: _dark ? Colors.white10 : const Color(0xFFEFF3F8),
              child: Icon(Icons.broken_image_outlined, color: _sub),
            ),
          ),
          if (deleting)
            Container(
              color: Colors.black45,
              child: const Center(
                child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)),
              ),
            )
          else
            PositionedDirectional(
              top: 6,
              end: 6,
              child: Material(
                color: Colors.black.withValues(alpha: 0.55),
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => _delete(name, planned: planned),
                  child: const Padding(
                    padding: EdgeInsets.all(5),
                    child: Icon(Icons.delete_outline_rounded, size: 16, color: Colors.white),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _videoBox(_VideoSlot slot, {required bool sky}) {
    if (slot.state == _VideoState.empty) {
      return InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _pickAndUploadVideo(sky: sky),
        child: CustomPaint(
          painter: _DashedRRect(color: _brand.withValues(alpha: 0.55)),
          child: Container(
            height: 92,
            decoration: BoxDecoration(
              color: _brand.withValues(alpha: _dark ? 0.1 : 0.05),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(sky ? Icons.flight_takeoff_rounded : Icons.video_call_rounded, color: _brand, size: 28),
                const SizedBox(width: 10),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('media_choose_video'.tr, style: _ts(14, weight: FontWeight.w700, color: _brand, height: 1.3)),
                    Text('media_video_hint'.tr, style: _ts(11.5, color: _sub, height: 1.3)),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    }

    final uploading = slot.state == _VideoState.uploading;
    final failed = slot.state == _VideoState.failed;
    final color = failed ? _danger : (uploading ? _brand : _green);
    final ctrl = slot.preview;
    final mb = slot.sizeBytes == null ? '' : '${(slot.sizeBytes! / (1024 * 1024)).toStringAsFixed(1)} MB';

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: 86,
              height: 64,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ctrl != null && ctrl.value.isInitialized
                      ? FittedBox(
                    fit: BoxFit.cover,
                    child: SizedBox(
                      width: ctrl.value.size.width,
                      height: ctrl.value.size.height,
                      child: VideoPlayer(ctrl),
                    ),
                  )
                      : Container(color: Colors.black12),
                  const Center(child: Icon(Icons.play_circle_fill_rounded, color: Colors.white, size: 26)),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(slot.fileName ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textDirection: TextDirection.ltr,
                    style: _ts(12.5, weight: FontWeight.w600, color: _text, height: 1.3)),
                if (mb.isNotEmpty) Text(mb, style: _ts(11.5, color: _sub, height: 1.3)),
                const SizedBox(height: 6),
                if (uploading) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: const LinearProgressIndicator(minHeight: 5, color: _brand),
                  ),
                  const SizedBox(height: 4),
                  Text('media_uploading_video'.tr, style: _ts(11.5, weight: FontWeight.w600, color: _brand, height: 1.2)),
                ] else
                  Row(children: [
                    Icon(failed ? Icons.error_rounded : Icons.check_circle_rounded, size: 15, color: color),
                    const SizedBox(width: 4),
                    Text((failed ? 'media_video_failed' : 'media_video_done').tr,
                        style: _ts(12, weight: FontWeight.w700, color: color, height: 1.2)),
                  ]),
              ],
            ),
          ),
          if (!uploading)
            TextButton(
              onPressed: () => _pickAndUploadVideo(sky: sky),
              child: Text((failed ? 'media_retry' : 'media_replace').tr,
                  style: _ts(12.5, weight: FontWeight.w700, color: _brand)),
            ),
        ],
      ),
    );
  }

  Widget _bottomBar() {
    final hint = _busy
        ? 'media_wait_upload'.tr
        : (_images.isEmpty ? 'media_need_one_image'.tr : 'media_ready'.tr);
    return Container(
      padding: EdgeInsets.fromLTRB(16, 10, 16, 12 + MediaQuery.of(context).padding.bottom),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.07), blurRadius: 18, offset: const Offset(0, -4))],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                _busy ? Icons.hourglass_top_rounded : (_canFinish ? Icons.check_circle_rounded : Icons.info_outline_rounded),
                size: 15,
                color: _canFinish ? _green : _sub,
              ),
              const SizedBox(width: 5),
              Flexible(child: Text(hint, style: _ts(12, color: _canFinish ? _green : _sub, height: 1.3))),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton(
              onPressed: _canFinish ? _finish : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: _navy,
                disabledBackgroundColor: _navy.withValues(alpha: 0.35),
                foregroundColor: Colors.white,
                disabledForegroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Text('media_finish'.tr, style: _ts(15.5, weight: FontWeight.w700, color: Colors.white, height: 1.2)),
                const SizedBox(width: 8),
                const Icon(Icons.check_rounded, size: 20),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

/// إطار متقطع لخانات "أضف".
class _DashedRRect extends CustomPainter {
  final Color color;
  const _DashedRRect({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke;
    final path = Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(16)));
    for (final m in path.computeMetrics()) {
      double d = 0;
      while (d < m.length) {
        canvas.drawPath(m.extractPath(d, d + 6), paint);
        d += 10;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRRect old) => old.color != color;
}