import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const BelajarMandiriApp());
}

class BelajarMandiriApp extends StatelessWidget {
  const BelajarMandiriApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Aplikasi Belajar',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),
      home: const HalamanUtamaBelajar(),
    );
  }
}

class MateriItem {
  final String id;
  final String judul;
  final String kontenTerkunci;
  final String catatanPribadi;

  MateriItem({
    required this.id,
    required this.judul,
    required this.kontenTerkunci,
    required this.catatanPribadi,
  });

  MateriItem copyWith({
    String? judul,
    String? kontenTerkunci,
    String? catatanPribadi,
  }) {
    return MateriItem(
      id: id,
      judul: judul ?? this.judul,
      kontenTerkunci: kontenTerkunci ?? this.kontenTerkunci,
      catatanPribadi: catatanPribadi ?? this.catatanPribadi,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'judul': judul,
      'kontenTerkunci': kontenTerkunci,
      'catatanPribadi': catatanPribadi,
    };
  }

  factory MateriItem.fromMap(Map<String, dynamic> map) {
    return MateriItem(
      id: map['id'] ?? '',
      judul: map['judul'] ?? 'Materi Tanpa Judul',
      kontenTerkunci: map['kontenTerkunci'] ?? '',
      catatanPribadi: map['catatanPribadi'] ?? '',
    );
  }
}

class HalamanUtamaBelajar extends StatefulWidget {
  const HalamanUtamaBelajar({super.key});

  @override
  State<HalamanUtamaBelajar> createState() => _HalamanUtamaBelajarState();
}

class _HalamanUtamaBelajarState extends State<HalamanUtamaBelajar> {
  static const String _storageKey = 'daftar_materi_belajar_v1';
  List<MateriItem> _semuaMateri = [];
  String _kataKunciCari = '';
  bool _sedangMemuat = true;

  @override
  void initState() {
    super.initState();
    _muatData();
  }

  Future<void> _muatData() async {
    final prefs = await SharedPreferences.getInstance();
    final rawJson = prefs.getString(_storageKey);

    if (rawJson != null && rawJson.isNotEmpty) {
      final List<dynamic> decoded = jsonDecode(rawJson);
      _semuaMateri = decoded
          .map((item) => MateriItem.fromMap(Map<String, dynamic>.from(item)))
          .toList();
    } else {
      _semuaMateri = [
        MateriItem(
          id: 'contoh-1',
          judul: 'Latihan Mengetik & Memahami Teks Terkunci',
          kontenTerkunci:
              'Teks materi ini dikunci agar tidak bisa disalin langsung. '
              'Ketik ulang intinya dengan bahasamu sendiri pada kolom catatan di bawah '
              'agar pemahamanmu lebih kuat dan tersimpan rapi.',
          catatanPribadi: '',
        ),
      ];
      await _simpanData();
    }

    if (mounted) {
      setState(() {
        _sedangMemuat = false;
      });
    }
  }

  Future<void> _simpanData() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(_semuaMateri.map((m) => m.toMap()).toList());
    await prefs.setString(_storageKey, encoded);
  }

  Future<void> _unggahFileMateri() async {
    final hasil = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['txt', 'md', 'csv'],
    );

    if (hasil == null || hasil.files.isEmpty) return;

    final fileDipilih = hasil.files.first;
    String isiTeks = '';

    if (fileDipilih.path != null) {
      isiTeks = await File(fileDipilih.path!).readAsString();
    } else if (fileDipilih.bytes != null) {
      isiTeks = utf8.decode(fileDipilih.bytes!);
    }

    if (isiTeks.trim().isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('File kosong atau tidak berisi teks.')),
      );
      return;
    }

    final judulBersih = fileDipilih.name.replaceAll(RegExp(r'\.[^.]+$'), '');
    final itemBaru = MateriItem(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      judul: judulBersih.isEmpty ? 'Materi Unggahan' : judulBersih,
      kontenTerkunci: isiTeks.trim(),
      catatanPribadi: '',
    );

    setState(() {
      _semuaMateri.insert(0, itemBaru);
    });
    await _simpanData();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Materi "${itemBaru.judul}" berhasil ditambahkan.')),
    );
  }

  Future<void> _bukaDetailMateri(MateriItem materi) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => HalamanDetailMateri(
          materiAwal: materi,
          onSimpanCatatan: (catatanBaru) async {
            final idx = _semuaMateri.indexWhere((m) => m.id == materi.id);
            if (idx != -1) {
              setState(() {
                _semuaMateri[idx] =
                    _semuaMateri[idx].copyWith(catatanPribadi: catatanBaru);
              });
              await _simpanData();
            }
          },
        ),
      ),
    );
  }

  Future<void> _hapusMateri(String id) async {
    setState(() {
      _semuaMateri.removeWhere((m) => m.id == id);
    });
    await _simpanData();
  }

  @override
  Widget build(BuildContext context) {
    final daftarTersaring = _semuaMateri.where((m) {
      final q = _kataKunciCari.trim().toLowerCase();
      if (q.isEmpty) return true;
      return m.judul.toLowerCase().contains(q) ||
          m.kontenTerkunci.toLowerCase().contains(q) ||
          m.catatanPribadi.toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ruang Belajar Mandiri'),
        actions: [
          IconButton(
            onPressed: _unggahFileMateri,
            icon: const Icon(Icons.upload_file),
            tooltip: 'Unggah File Teks (.txt / .md)',
          ),
        ],
      ),
      body: _sedangMemuat
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: TextField(
                    onChanged: (nilai) {
                      setState(() {
                        _kataKunciCari = nilai;
                      });
                    },
                    decoration: InputDecoration(
                      hintText: 'Cari materi atau catatan...',
                      prefixIcon: const Icon(Icons.search),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: daftarTersaring.isEmpty
                      ? const Center(
                          child: Text('Belum ada materi yang cocok.'),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: daftarTersaring.length,
                          itemBuilder: (context, index) {
                            final item = daftarTersaring[index];
                            final sudahAdaCatatan =
                                item.catatanPribadi.trim().isNotEmpty;
                            return Card(
                              margin: const EdgeInsets.only(bottom: 12),
                              child: ListTile(
                                title: Text(
                                  item.judul,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold),
                                ),
                                subtitle: Text(
                                  sudahAdaCatatan
                                      ? 'Catatan pribadi sudah terisi'
                                      : 'Belum ada catatan — ketuk untuk mulai menulis',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.lock_outline,
                                      color: Colors.grey.shade600,
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete_outline),
                                      onPressed: () => _hapusMateri(item.id),
                                    ),
                                  ],
                                ),
                                onTap: () => _bukaDetailMateri(item),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _unggahFileMateri,
        icon: const Icon(Icons.add),
        label: const Text('Unggah Materi'),
      ),
    );
  }
}

class HalamanDetailMateri extends StatefulWidget {
  final MateriItem materiAwal;
  final Future<void> Function(String catatanBaru) onSimpanCatatan;

  const HalamanDetailMateri({
    super.key,
    required this.materiAwal,
    required this.onSimpanCatatan,
  });

  @override
  State<HalamanDetailMateri> createState() => _HalamanDetailMateriState();
}

class _HalamanDetailMateriState extends State<HalamanDetailMateri> {
  late final TextEditingController _catatanController;
  bool _sedangMenyimpan = false;

  @override
  void initState() {
    super.initState();
    _catatanController =
        TextEditingController(text: widget.materiAwal.catatanPribadi);
  }

  @override
  void dispose() {
    _catatanController.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    setState(() {
      _sedangMenyimpan = true;
    });
    await widget.onSimpanCatatan(_catatanController.text);
    if (!mounted) return;
    setState(() {
      _sedangMenyimpan = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Catatan pribadimu tersimpan.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.materiAwal.judul),
        actions: [
          IconButton(
            onPressed: _sedangMenyimpan ? null : _simpan,
            icon: const Icon(Icons.save),
            tooltip: 'Simpan Catatan',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: const [
                Icon(Icons.lock, size: 18),
                SizedBox(width: 6),
                Text(
                  'Teks Materi Terkunci (Tidak Dapat Disalin)',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: GestureDetector(
                onLongPress: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                          'Teks dikunci. Ketik ulang dengan bahasamu sendiri.'),
                      duration: Duration(seconds: 1),
                    ),
                  );
                },
                child: Text(
                  widget.materiAwal.kontenTerkunci,
                  style: const TextStyle(fontSize: 16, height: 1.5),
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Catatan & Uraian Bahasa Sendiri',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _catatanController,
              maxLines: 8,
              contextMenuBuilder: (context, editableTextState) {
                final filteredItems = editableTextState.contextMenuButtonItems
                    .where((item) => item.type != ContextMenuButtonType.paste)
                    .toList();
                return AdaptiveTextSelectionToolbar.buttonItems(
                  anchors: editableTextState.contextMenuAnchors,
                  buttonItems: filteredItems,
                );
              },
              inputFormatters: [
                FilteringTextInputFormatter.deny(RegExp(r'[\u0000-\u0008\u000B-\u001F]')),
              ],
              decoration: InputDecoration(
                hintText: 'Ketik ringkasan atau jawabanmu dengan bahasa sendiri di sini...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _sedangMenyimpan ? null : _simpan,
              icon: const Icon(Icons.check),
              label: Text(_sedangMenyimpan ? 'Menyimpan...' : 'Simpan Catatan'),
            ),
          ],
        ),
      ),
    );
  }
}
