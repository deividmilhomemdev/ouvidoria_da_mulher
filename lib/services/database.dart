import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/material.dart'; // Necessário para usar TimeOfDay

class DatabaseService {
  final supabase = Supabase.instance.client;

  // ===========================================================================
  // 1. LOGIN
  // ===========================================================================
  Future<Map<String, dynamic>?> getUsuarioPorEmail(String email) async {
    try {
      final data = await supabase
          .from('tb_usuario')
          .select()
          .ilike('email', email)
          .maybeSingle();
      return data;
    } catch (e) {
      print('Erro ao buscar usuário: $e');
      rethrow;
    }
  }

  // ===========================================================================
  // 2. CADASTRO (Retorna dados para login automático)
  // ===========================================================================
  Future<Map<String, dynamic>> criarUsuario({
    required String email,
    required String nome,
    required String crp,
  }) async {
    try {
      final dadosUsuario = await supabase
          .from('tb_usuario')
          .insert({
        'email': email,
        'nome_usuario': nome,
        'crp': crp,
        'acesso_adm': 0, // Garante que nasce comum
      })
          .select()
          .single();
      return dadosUsuario;
    } catch (e) {
      print('Erro ao criar usuário: $e');
      rethrow;
    }
  }

  // ===========================================================================
  // 3. HOME (Lista de Assistidas)
  // ===========================================================================
  Future<List<Map<String, dynamic>>> getAssistidas(int idUsuario) async {
    try {
      final data = await supabase
          .from('tb_assistida')
          .select()
          .eq('id_usuario', idUsuario)
          .order('nome', ascending: true);
      return List<Map<String, dynamic>>.from(data);
    } catch (e) {
      print('Erro ao buscar assistidas: $e');
      rethrow;
    }
  }

  // ===========================================================================
  // 4. AGENDAMENTO (Cascata)
  // ===========================================================================
  Future<void> realizarAgendamentoCompleto({
    required int idUsuario,
    required String nomeAssistida,
    required String contatoAssistida,
    required int numeroSessao,
    required DateTime dataSessao,
    required TimeOfDay horarioSessao,
  }) async {
    try {
      // PASSO A: Criar Assistida
      final dadosAssistida = await supabase
          .from('tb_assistida')
          .insert({
        'id_usuario': idUsuario,
        'nome': nomeAssistida,
        'contato': contatoAssistida,
        'status_atendimento': '1',
      })
          .select()
          .single();

      final int idAssistidaGerado = dadosAssistida['id_assistida'];
      final horarioFormatado = '${horarioSessao.hour}:${horarioSessao.minute}:00';

      // PASSO B: Criar Sessão
      await supabase.from('tb_sessao').insert({
        'id_assistida': idAssistidaGerado,
        'numero_sessao': numeroSessao,
        'data_sessao': dataSessao.toIso8601String(),
        'horario_sessao': horarioFormatado,
        'indicador_desistencia': '0',
        'indicador_sessao_realizada': '0',
      });
    } catch (e) {
      print('Erro crítico no agendamento: $e');
      rethrow;
    }
  }

  // ===========================================================================
  // 5. VALIDAÇÃO (Pendentes) - COM FILTRO DE STATUS ATIVO
  // ===========================================================================
  Future<List<Map<String, dynamic>>> getSessoesPendentes(int idUsuario) async {
    try {
      final data = await supabase
          .from('tb_sessao')
      // Selecionamos também o status para garantir
          .select('*, tb_assistida!inner(id_usuario, nome, status_atendimento)')
          .eq('indicador_sessao_realizada', '0')
          .eq('indicador_desistencia', '0')
          .eq('tb_assistida.id_usuario', idUsuario)
      // AQUI ESTÁ A MÁGICA: Só traz se a assistida estiver ATIVA (1)
          .eq('tb_assistida.status_atendimento', '1')
          .order('data_sessao', ascending: true);

      return List<Map<String, dynamic>>.from(data);
    } catch (e) {
      print('Erro ao buscar sessões pendentes: $e');
      rethrow;
    }
  }

  Future<void> marcarSessaoRealizada(int idSessao) async {
    await supabase.from('tb_sessao').update({'indicador_sessao_realizada': '1'}).eq('id_sessao', idSessao);
  }

  Future<void> registrarDesistencia(int idSessao) async {
    await supabase.from('tb_sessao').update({'indicador_desistencia': '1'}).eq('id_sessao', idSessao);
  }


  // ===========================================================================
  // 6. DASHBOARD E HISTÓRICO (Para a tela Sessões Registradas)
  // ===========================================================================

  // Conta quantos pacientes estão ativos (Status = 1)
  Future<int> countAssistidasAtivas(int idUsuario) async {
    try {
      final response = await supabase
          .from('tb_assistida')
          .count()
          .eq('id_usuario', idUsuario)
          .eq('status_atendimento', '1');
      return response;
    } catch (e) {
      return 0;
    }
  }

  // Busca histórico completo trazendo também o CONTATO
  Future<List<Map<String, dynamic>>> getHistoricoSessoes(int idUsuario) async {
    try {
      final data = await supabase
          .from('tb_sessao')
          .select('*, tb_assistida!inner(id_usuario, nome, contato)') // Trazendo contato aqui
          .eq('tb_assistida.id_usuario', idUsuario)
          .order('data_sessao', ascending: false);
      return List<Map<String, dynamic>>.from(data);
    } catch (e) {
      print('Erro ao buscar histórico: $e');
      rethrow;
    }
  }

  // ===========================================================================
  // 7. INFORMAÇÕES (CMS)
  // ===========================================================================
  Future<List<Map<String, dynamic>>> getInformacoes() async {
    try {
      final data = await supabase
          .from('tb_informacoes')
          .select()
          .order('ordem', ascending: true);
      return List<Map<String, dynamic>>.from(data);
    } catch (e) {
      return [];
    }
  }

  // ===========================================================================
  // 8. GESTÃO ADMINISTRATIVA (NOVOS MÉTODOS) 👮‍♂️
  // ===========================================================================

  // Lista todos os usuários para o Admin ver
  Future<List<Map<String, dynamic>>> getAllUsuarios() async {
    try {
      final data = await supabase
          .from('tb_usuario')
          .select()
          .order('nome_usuario', ascending: true);
      return List<Map<String, dynamic>>.from(data);
    } catch (e) {
      print('Erro ao buscar todos usuários: $e');
      rethrow;
    }
  }

  // Promove um usuário a Admin (acesso_adm = 1)
  Future<void> promoverParaAdmin(int idUsuario) async {
    await supabase.from('tb_usuario').update({'acesso_adm': 1}).eq('id_usuario', idUsuario);
  }

  // Busca TODAS as assistidas e traz quem é o psicólogo responsável (JOIN)
  Future<List<Map<String, dynamic>>> getAllAssistidasAdmin() async {
    try {
      // Fazemos o JOIN para saber o nome do psicólogo atual
      final data = await supabase
          .from('tb_assistida')
          .select('*, tb_usuario(id_usuario, nome_usuario)')
          .order('nome', ascending: true);
      return List<Map<String, dynamic>>.from(data);
    } catch (e) {
      print('Erro ao buscar assistidas admin: $e');
      rethrow;
    }
  }

  // Transfere a assistida para outro psicólogo
  Future<void> transferirAssistida(int idAssistida, int novoIdUsuario) async {
    await supabase.from('tb_assistida').update({'id_usuario': novoIdUsuario}).eq('id_assistida', idAssistida);
  }

  // Ativa (1) ou Desativa (0) o atendimento
  Future<void> alterarStatusAssistida(int idAssistida, String novoStatus) async {
    await supabase.from('tb_assistida').update({'status_atendimento': novoStatus}).eq('id_assistida', idAssistida);
  }
}