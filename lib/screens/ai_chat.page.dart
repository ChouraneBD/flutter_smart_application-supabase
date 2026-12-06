import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class AIChatPage extends StatefulWidget {
  const AIChatPage({super.key});

  @override
  State<AIChatPage> createState() => _AIChatPageState();
}

class _AIChatPageState extends State<AIChatPage> {
  static const int _maxUploadBytes = 10 * 1024 * 1024;

  final TextEditingController _questionController = TextEditingController();
  PlatformFile? _selectedFile;
  String? _documentId;
  List<String> _sources = [];
  String _answer = '';
  String _error = '';
  bool _isUploading = false;
  bool _isLoading = false;

  String get _apiHost => kIsWeb ? 'localhost' : '10.0.2.2';

  Uri _apiUri(String path) => Uri.parse('http://$_apiHost:8000$path');

  Future<void> _pickDocument() async {
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['pdf', 'txt'],
      );
      if (files.isEmpty || !mounted) return;

      final file = files.single;
      setState(() {
        _selectedFile = file;
        _documentId = null;
        _answer = '';
        _sources = [];
        _error = '';
      });

      final fileSize = await file.length();
      if (!mounted) return;
      if (fileSize == null) {
        setState(() {
          _error = 'Impossible de déterminer la taille du fichier.';
        });
        return;
      }
      if (fileSize > _maxUploadBytes) {
        setState(() {
          _error = 'Le fichier ne doit pas dépasser 10 Mo.';
        });
        return;
      }
      await _uploadDocument(file);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = 'Impossible de sélectionner le fichier : $error';
      });
    }
  }

  Future<void> _uploadDocument(PlatformFile file) async {
    if (!mounted) return;

    setState(() {
      _isUploading = true;
      _error = '';
    });

    try {
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      final request =
          http.MultipartRequest('POST', _apiUri('/documents/upload'))
            ..files.add(
              http.MultipartFile.fromBytes('file', bytes, filename: file.name),
            );
      final streamedResponse = await request.send().timeout(
        const Duration(minutes: 5),
      );
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode != 200) {
        throw Exception(_serverError(response));
      }

      final data = jsonDecode(utf8.decode(response.bodyBytes));
      if (data is! Map<String, dynamic> ||
          data['document_id'] is! String ||
          data['document_id'].toString().isEmpty) {
        throw const FormatException('Réponse invalide du serveur.');
      }

      if (!mounted) return;
      setState(() {
        _documentId = data['document_id'] as String;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _documentId = null;
        _error = 'Échec de l’indexation du document : $error';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isUploading = false;
        });
      }
    }
  }

  String _serverError(http.Response response) {
    try {
      final body = jsonDecode(utf8.decode(response.bodyBytes));
      if (body is Map<String, dynamic> && body['detail'] is String) {
        return body['detail'] as String;
      }
    } on FormatException {
      // Use the status code below when the server response is not JSON.
    }
    return 'Erreur du serveur (${response.statusCode}).';
  }

  Future<void> _askQuestion() async {
    final question = _questionController.text.trim();
    final documentId = _documentId;
    if (question.isEmpty || documentId == null || _isLoading || _isUploading) {
      return;
    }

    setState(() {
      _isLoading = true;
      _answer = '';
      _sources = [];
      _error = '';
    });

    try {
      final response = await http
          .post(
            _apiUri('/chat'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'question': question, 'document_id': documentId}),
          )
          .timeout(const Duration(seconds: 130));

      if (response.statusCode != 200) {
        throw Exception(_serverError(response));
      }
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      if (data is! Map<String, dynamic> || data['answer'] is! String) {
        throw const FormatException('Réponse invalide du serveur.');
      }

      if (!mounted) return;
      setState(() {
        _answer = data['answer'] as String;
        _sources = (data['sources'] as List<dynamic>? ?? [])
            .map((source) => source.toString())
            .toList();
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = 'Impossible d’obtenir une réponse : $error';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _questionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final canAsk = _documentId != null && !_isUploading && !_isLoading;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Assistant documentaire'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _isUploading || _isLoading ? null : _pickDocument,
                icon: const Icon(Icons.upload_file),
                label: const Text('Choisir un fichier PDF ou TXT'),
              ),
            ),
            if (_selectedFile != null) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.description, color: Colors.indigo),
                  const SizedBox(width: 8),
                  Expanded(child: Text(_selectedFile!.name)),
                  if (_documentId != null)
                    const Icon(Icons.check_circle, color: Colors.green),
                ],
              ),
            ],
            if (_isUploading) ...[
              const SizedBox(height: 8),
              const LinearProgressIndicator(),
              const SizedBox(height: 4),
              const Text('Envoi et indexation du document…'),
            ],
            const SizedBox(height: 16),
            TextField(
              controller: _questionController,
              enabled: canAsk,
              onSubmitted: canAsk ? (_) => _askQuestion() : null,
              decoration: const InputDecoration(
                labelText: 'Posez une question sur le document',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.smart_toy),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: canAsk ? _askQuestion : null,
                icon: const Icon(Icons.send),
                label: const Text('Envoyer la question'),
              ),
            ),
            if (_error.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(_error, style: const TextStyle(color: Colors.red)),
            ],
            const SizedBox(height: 16),
            if (_isLoading) const CircularProgressIndicator(),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_answer, style: const TextStyle(fontSize: 17)),
                    const SizedBox(height: 20),
                    if (_sources.isNotEmpty) ...[
                      const Divider(),
                      const Text(
                        'Sources consultées :',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.indigo,
                        ),
                      ),
                      const SizedBox(height: 10),
                      for (final source in _sources)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.description,
                                size: 20,
                                color: Colors.indigo,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  source,
                                  style: const TextStyle(fontSize: 15),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
