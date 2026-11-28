import 'dart:async';
import 'dart:io';

import 'package:calculator/features/tools/domain/voice_grammar.dart';
import 'package:calculator/features/tools/presentation/tool_fields.dart';
import 'package:calculator/l10n/gen/app_localizations.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:speech_to_text/speech_to_text.dart';

class CaptureMathPage extends StatefulWidget {
  const new({required this.voice, super.key});

  final bool voice;

  @override
  State<CaptureMathPage> createState() => _CaptureMathPageState();
}

class _CaptureMathPageState extends State<CaptureMathPage> {
  static const _platform = MethodChannel('calculator/tools');
  static const _languages = {
    'en': 'English',
    'hi': 'हिन्दी',
    'hinglish': 'Hinglish',
  };
  final _expression = TextEditingController();
  SpeechToText? _speech;
  VoiceGrammar? _grammar;
  String _language = 'en';
  bool _busy = false;
  bool _listening = false;
  bool _unavailable = false;

  @override
  void dispose() {
    final speech = _speech;
    if (speech != null) {
      speech
        ..errorListener = null
        ..statusListener = null;
      unawaited(speech.cancel());
    }
    _expression.dispose();
    super.dispose();
  }

  Future<void> _photo() async {
    setState(() {
      _busy = true;
      _unavailable = false;
    });
    try {
      final photo = await ImagePicker().pickImage(
        source: ImageSource.camera,
        maxWidth: 2048,
        maxHeight: 2048,
      );
      if (photo == null) return;
      final recognizer = TextRecognizer();
      try {
        final output = await recognizer.processImage(
          InputImage.fromFilePath(photo.path),
        );
        if (!mounted) return;
        _expression.text = output.text.trim();
        if (_expression.text.isEmpty) _unavailable = true;
      } finally {
        await recognizer.close();
        try {
          await File(photo.path).delete();
        } on FileSystemException {
          // The temporary image may already have been removed by the OS.
        }
      }
    } on Exception {
      _unavailable = true;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _listen() async {
    if (_listening) {
      await _speech?.stop();
      if (mounted) setState(() => _listening = false);
      return;
    }
    final language = _language;
    setState(() {
      _busy = true;
      _unavailable = false;
    });
    try {
      if (Platform.isAndroid &&
          !(await _platform.invokeMethod<bool>('supportsOfflineSpeech') ??
              false)) {
        _unavailable = true;
        return;
      }
      if (!mounted) return;
      final grammar = await rootBundle.loadString(
        'assets/voice/grammars/$language.json',
      );
      _grammar = JsonVoiceGrammar(grammar);
      if (!mounted) return;
      final speech = _speech ??= SpeechToText();
      void statusChanged(String status) {
        if (mounted) setState(() => _listening = status == 'listening');
      }

      final ready = await speech.initialize(
        options: [SpeechToText.androidNoBluetooth, SpeechToText.iosNoBluetooth],
      );
      speech
        ..statusListener = statusChanged
        ..errorListener = (_) {
          if (mounted) {
            setState(() {
              _listening = false;
              _unavailable = true;
            });
          }
        };
      if (!mounted) return;
      if (!ready) {
        _unavailable = true;
        return;
      }
      final locales = await speech.locales();
      if (!mounted) return;
      final languageCode = language == 'en' ? 'en' : 'hi';
      final available = locales
          .where(
            (locale) => locale.localeId.toLowerCase().startsWith(languageCode),
          )
          .toList();
      if (available.isEmpty) {
        _unavailable = true;
        return;
      }
      final locale = available.firstWhere(
        (entry) =>
            entry.localeId.toLowerCase().replaceAll('-', '_') ==
            '${languageCode}_in',
        orElse: () => available.first,
      );
      await speech.listen(
        listenOptions: SpeechListenOptions(
          onDevice: true,
          localeId: locale.localeId,
          listenFor: const Duration(seconds: 20),
        ),
        onResult: (value) {
          if (mounted) setState(() => _expression.text = value.recognizedWords);
        },
      );
    } on Exception {
      _unavailable = true;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _confirm() {
    final text = _expression.text.trim();
    if (text.isEmpty) return;
    final command = widget.voice
        ? _grammar?.parse(text) ?? SpokenExpression(text)
        : SpokenExpression(
            text.replaceAll(RegExp(r'\s*=$'), '').replaceAll('−', '-'),
          );
    Navigator.of(context).pop(command);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(widget.voice ? l.voiceInput : l.cameraMath)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (widget.voice)
              DropdownButton<String>(
                isExpanded: true,
                value: _language,
                items: [
                  for (final entry in _languages.entries)
                    DropdownMenuItem(
                      value: entry.key,
                      child: Text(entry.value),
                    ),
                ],
                onChanged: _busy || _listening
                    ? null
                    : (language) {
                        if (language == null) return;
                        setState(() {
                          _language = language;
                          _grammar = null;
                          _expression.clear();
                        });
                      },
              ),
            OutlinedButton.icon(
              onPressed: _busy
                  ? null
                  : widget.voice
                  ? _listen
                  : _photo,
              icon: Icon(
                widget.voice ? Icons.mic_outlined : Icons.camera_alt_outlined,
              ),
              label: Text(
                widget.voice ? (_listening ? l.stop : l.listen) : l.takePhoto,
              ),
            ),
            if (_busy) const LinearProgressIndicator(),
            if (_unavailable)
              Text(widget.voice ? l.voiceUnavailable : l.cameraUnavailable),
            const SizedBox(height: 16),
            ToolField(
              label: l.reviewExpression,
              controller: _expression,
              onChanged: (_) => setState(() {}),
              keyboardType: TextInputType.text,
            ),
            FilledButton(
              onPressed: _busy || _listening || _expression.text.trim().isEmpty
                  ? null
                  : _confirm,
              child: Text(l.useInput),
            ),
          ],
        ),
      ),
    );
  }
}
