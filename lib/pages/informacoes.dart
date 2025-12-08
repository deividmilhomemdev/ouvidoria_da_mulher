import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
// Certifique-se que o caminho para o seu database está correto
import '../services/database.dart';

class MaisInfo extends StatefulWidget {
  const MaisInfo({super.key});

  @override
  State<MaisInfo> createState() => _MaisInfoState();
}

class _MaisInfoState extends State<MaisInfo> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _infos = [];

  @override
  void initState() {
    super.initState();
    _carregarConteudo();
  }

  Future<void> _carregarConteudo() async {
    try {
      final db = DatabaseService();
      final dados = await db.getInformacoes();

      if (mounted) {
        setState(() {
          _infos = dados;
          _isLoading = false;
        });
      }
    } catch (e) {
      print("Erro ao carregar informações: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Mais Informações")),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _infos.isEmpty
          ? const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.info_outline, size: 60, color: Colors.grey),
            SizedBox(height: 10),
            Text("Nenhuma informação disponível."),
          ],
        ),
      )
          : ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: _infos.length,
        itemBuilder: (context, index) {
          final item = _infos[index];

          IconData icone;
          Color corIcone;

          switch (item['tipo']) {
            case 'pdf':
              icone = Icons.picture_as_pdf;
              corIcone = Colors.red;
              break;
            case 'imagem':
              icone = Icons.image;
              corIcone = Colors.blue;
              break;
            case 'texto':
            default:
              icone = Icons.article;
              corIcone = Colors.orange;
          }

          return Card(
            elevation: 2,
            margin: const EdgeInsets.only(bottom: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: corIcone.withOpacity(0.1),
                child: Icon(icone, color: corIcone),
              ),
              title: Text(
                item['titulo'] ?? 'Sem Título',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(
                item['descricao'] ?? '',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
              onTap: () => _abrirConteudo(context, item),
            ),
          );
        },
      ),
    );
  }

  void _abrirConteudo(BuildContext context, Map<String, dynamic> info) {
    final tipo = info['tipo'];
    final url = info['url'] ?? ''; // Pega a URL do banco (pode ser link ou arquivo)
    final titulo = info['titulo'] ?? 'Detalhe';
    final conteudo = info['conteudo'] ?? '';

    if (tipo == 'texto') {
      // AGORA PASSAMOS A URL TAMBÉM PARA A PÁGINA DE TEXTO
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => DetalheTextoPage(
            titulo: titulo,
            conteudo: conteudo,
            linkUrl: url, // Passando a URL opcional
          ),
        ),
      );
    } else if (tipo == 'imagem') {
      if (url.isNotEmpty) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => DetalheImagemPage(titulo: titulo, url: url),
          ),
        );
      } else {
        _mostrarErro(context, "URL da imagem não encontrada.");
      }
    } else if (tipo == 'pdf') {
      if (url.isNotEmpty) {
        _abrirLinkExterno(context, url);
      } else {
        _mostrarErro(context, "Link do PDF indisponível.");
      }
    }
  }

  Future<void> _abrirLinkExterno(BuildContext context, String url) async {
    final uri = Uri.parse(url);
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        // Fallback
        await launchUrl(uri, mode: LaunchMode.platformDefault);
      }
    } catch (e) {
      print("Erro URL: $e");
      _mostrarErro(context, "Não foi possível abrir o link.");
    }
  }

  void _mostrarErro(BuildContext context, String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: Colors.red));
  }
}

// ==========================================
// TELA DE TEXTO COM LINK OPCIONAL (Atualizada!)
// ==========================================
class DetalheTextoPage extends StatelessWidget {
  final String titulo;
  final String conteudo;
  final String? linkUrl; // URL Opcional

  const DetalheTextoPage({
    super.key,
    required this.titulo,
    required this.conteudo,
    this.linkUrl,
  });

  Future<void> _abrirLink() async {
    if (linkUrl == null || linkUrl!.isEmpty) return;
    final uri = Uri.parse(linkUrl!);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(titulo)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // O Texto principal
            Text(
              conteudo,
              style: const TextStyle(fontSize: 16, height: 1.6, color: Colors.black87),
              textAlign: TextAlign.justify,
            ),

            const SizedBox(height: 30),

            // O BOTÃO MÁGICO: Só aparece se tiver link!
            if (linkUrl != null && linkUrl!.isNotEmpty)
              Center(
                child: ElevatedButton.icon(
                  onPressed: _abrirLink,
                  icon: const Icon(Icons.link),
                  label: const Text("Acessar Página Oficial"),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class DetalheImagemPage extends StatelessWidget {
  final String titulo;
  final String url;

  const DetalheImagemPage({
    super.key,
    required this.titulo,
    required this.url,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(titulo)),
      backgroundColor: Colors.black,
      body: Center(
        child: InteractiveViewer(
          child: Image.network(
            url,
            fit: BoxFit.contain,
            loadingBuilder: (context, child, loadingProgress) {
              if (loadingProgress == null) return child;
              return const CircularProgressIndicator(color: Colors.white);
            },
            errorBuilder: (context, error, stackTrace) {
              return const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.broken_image, color: Colors.white, size: 50),
                  SizedBox(height: 10),
                  Text("Erro ao carregar imagem", style: TextStyle(color: Colors.white)),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}