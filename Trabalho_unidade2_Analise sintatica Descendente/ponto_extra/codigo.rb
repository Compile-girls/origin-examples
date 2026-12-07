# frozen_string_literal: true
 
# =============================================================================
# Analisador sintático descendente recursivo (preditivo) para a gramática G'
#
#   (1)  S  -> a [ A ] S'
#   (2)  S' -> [ A ] S'
#   (3)  S' -> λ
#   (4)  A  -> B
#   (5)  A  -> S
#   (6)  B  -> C B'
#   (7)  B' -> : C
#   (8)  B' -> λ
#   (9)  C  -> c
#   (10) C  -> λ
#
# Cada não-terminal é um método. A produção é escolhida olhando só o símbolo
# de lookahead, exatamente como na tabela LL(1) (cada "when" corresponde às
# colunas preenchidas da linha daquele não-terminal):
#
#          a    [    ]    c    :    $
#     S    1
#     S'        2    3              3
#     A    5         4    4    4
#     B              6    6    6
#     B'             8         7
#     C              10   9    10
#
# Uso:
#   ruby analisador_ll1.rb                  # roda as duas expressões do trabalho
#   ruby analisador_ll1.rb 'a[c:c]'         # analisa a cadeia informada
#   ruby analisador_ll1.rb --trace 'a[c]'   # mostra as produções aplicadas
# =============================================================================
 
# Erro sintático: guarda a posição (base 1), o símbolo lido e os esperados.
class ErroSintatico < StandardError
  attr_reader :posicao, :encontrado, :esperados
 
  def initialize(posicao, encontrado, esperados)
    @posicao = posicao
    @encontrado = encontrado
    @esperados = esperados
    super("Erro sintático no caractere #{posicao}: encontrado #{nome(encontrado)}, " \
          "esperado #{lista(esperados)}")
  end
 
  private
 
  # "'c', ':' ou ']'"
  def lista(simbolos)
    nomes = simbolos.map { |s| nome(s) }
    return nomes.first if nomes.size == 1
 
    "#{nomes[0..-2].join(', ')} ou #{nomes.last}"
  end
 
  def nome(simbolo)
    simbolo == '$' ? 'fim da entrada' : "'#{simbolo}'"
  end
end
 
class AnalisadorLL1
  FIM = '$'
 
  def initialize(entrada, trace: false)
    @entrada = entrada
    @trace = trace
    @pos = 0
    @nivel = 0
  end
 
  # Retorna true se a cadeia pertence à linguagem; senão levanta ErroSintatico.
  def analisar
    @pos = 0
    @nivel = 0
    parse_s
    consumir(FIM) # depois de S só pode restar o fim da entrada ($)
    true
  end
 
  private
 
  # --- utilidades -----------------------------------------------------------
 
  def lookahead
    @entrada[@pos] || FIM
  end
 
  # Casa um terminal: compara com o lookahead e avança.
  def consumir(esperado)
    erro!([esperado]) unless lookahead == esperado
    log("casa '#{esperado}'") unless esperado == FIM
    @pos += 1 unless esperado == FIM
  end
 
  def erro!(esperados)
    raise ErroSintatico.new(@pos + 1, lookahead, esperados)
  end
 
  # Registra a produção usada (para --trace) e executa o corpo indentado.
  def produzir(texto, numero)
    log("#{texto}   [produção #{numero}]")
    return unless block_given?
 
    @nivel += 1
    yield
  ensure
    @nivel -= 1 if block_given?
  end
 
  def log(mensagem)
    puts "#{'  ' * @nivel}#{mensagem}" if @trace
  end
 
  # --- um método por não-terminal ------------------------------------------
 
  # S -> a [ A ] S'
  def parse_s
    case lookahead
    when 'a'
      produzir("S -> a [ A ] S'", 1) do
        consumir('a')
        consumir('[')
        parse_a
        consumir(']')
        parse_s_linha
      end
    else
      erro!(%w[a])
    end
  end
 
  # S' -> [ A ] S'  |  λ
  def parse_s_linha
    case lookahead
    when '['
      produzir("S' -> [ A ] S'", 2) do
        consumir('[')
        parse_a
        consumir(']')
        parse_s_linha
      end
    when ']', FIM # FOLLOW(S') = { ], $ }
      produzir("S' -> λ", 3)
    else
      erro!(['[', ']', FIM])
    end
  end
 
  # A -> B  |  S
  def parse_a
    case lookahead
    when 'a' # FIRST(S)
      produzir('A -> S', 5) { parse_s }
    when 'c', ':', ']' # FIRST(B) e FOLLOW(A), pois B é anulável
      produzir('A -> B', 4) { parse_b }
    else
      erro!(['a', 'c', ':', ']'])
    end
  end
 
  # B -> C B'
  def parse_b
    case lookahead
    when 'c', ':', ']'
      produzir("B -> C B'", 6) do
        parse_c
        parse_b_linha
      end
    else
      erro!(['c', ':', ']'])
    end
  end
 
  # B' -> : C  |  λ
  def parse_b_linha
    case lookahead
    when ':'
      produzir("B' -> : C", 7) do
        consumir(':')
        parse_c
      end
    when ']' # FOLLOW(B') = { ] }
      produzir("B' -> λ", 8)
    else
      erro!([':', ']'])
    end
  end
 
  # C -> c  |  λ
  def parse_c
    case lookahead
    when 'c'
      produzir('C -> c', 9) { consumir('c') }
    when ':', ']' # FOLLOW(C) = { :, ] }
      produzir('C -> λ', 10)
    else
      erro!(['c', ':', ']'])
    end
  end
end
 
# --- execução pela linha de comando ------------------------------------------
if $PROGRAM_NAME == __FILE__
  trace = !ARGV.delete('--trace').nil?
  entradas = ARGV.empty? ? ['a[a[:c]][]', 'a[a[:a]]'] : ARGV
 
  entradas.each do |entrada|
    puts "Entrada: #{entrada}"
    begin
      AnalisadorLL1.new(entrada, trace: trace).analisar
      puts '  => ACEITA'
    rescue ErroSintatico => e
      puts "  => REJEITADA: #{e.message}"
    end
    puts
  end
end
