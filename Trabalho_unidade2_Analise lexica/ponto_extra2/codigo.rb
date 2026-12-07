const LETRA = '[A-ZÀ-ÖØ-Ý]';
const PALAVRA = `${LETRA}{2,}`;
const SOBRENOME = `${PALAVRA}(?: ${PALAVRA})*`;
const INICIAL = `${LETRA}\\.`;
const INFIXO = '(?:de|da|e)\\.';
const INICIAIS = `${INICIAL}(?: (?:${INICIAL}|${INFIXO}))*`;
const AUTOR = `${SOBRENOME}, ${INICIAIS}`;

const AUTOR_RE = new RegExp(AUTOR, 'g');
const LISTA_RE = new RegExp(`^(?:${AUTOR}(?: ${AUTOR})*|${AUTOR} et al\\.)$`);

// Resumo de uma lista aceita: nº de autores e se termina em "et al."
function resumo(lista) {
  const etAl = lista.endsWith(' et al.');
  const n = (lista.match(AUTOR_RE) || []).length;
  return `${n} autor${n === 1 ? '' : 'es'}${etAl ? ' + et al.' : ''}`;
}

function testar(lista) {
  return LISTA_RE.test(lista) ? [true, resumo(lista)] : [false, null];
}

const EXEMPLOS = [
  {
    cadeia: 'SILVA, J.',
    esperado: true,
    forma: 'autor único, forma básica',
  },
  {
    cadeia: 'ALVES FILHO, S. M.',
    esperado: true,
    forma: 'sufixo no sobrenome e duas iniciais',
  },
  {
    cadeia: 'SOUZA, J. da. S. e. SANTOS JÚNIOR, A. PEREIRA, M. de. L.',
    esperado: true,
    forma: 'infixos com ponto, acento e lista de 3 autores',
  },
  {
    cadeia: 'ALVES FILHO, S. et al.',
    esperado: true,
    forma: 'um autor seguido de "et al."',
  },
  {
    cadeia: 'Silva, J.',
    esperado: false,
    forma: 'sobrenome não está em maiúsculas',
  },
  {
    cadeia: 'SILVA, J. ALVES, M',
    esperado: false,
    forma: 'última inicial sem ponto',
  },
  {
    cadeia: 'SILVA, J. S. e ALVES, M.',
    esperado: false,
    forma: 'infixo "e" sem o ponto',
  },
  {
    cadeia: 'SILVA, J. ALVES, M. et al.',
    esperado: false,
    forma: '"et al." depois de mais de um autor',
  },
];

function imprimir(cadeia, esperado, forma) {
  const [aceita, info] = testar(cadeia);
  const status = (aceita ? 'ACEITA' : 'REJEITADA').padEnd(10);
  const extra = aceita ? ` [${info}]` : '';
  let conf = '';
  if (esperado !== undefined) {
    conf = aceita === esperado ? '  ✔' : '  ✘ (diferente do esperado!)';
  }
  console.log(`${status} ${`"${cadeia}"`.padEnd(58)}${extra}${conf}`);
  if (forma) console.log(`${' '.repeat(10)} ↳ ${forma}`);
}

if (require.main === module) {
  const args = process.argv.slice(2);
  if (args.length === 0) {
    console.log('=== Exemplos CORRETOS (4) ===');
    EXEMPLOS.filter((e) => e.esperado).forEach((e) =>
      imprimir(e.cadeia, e.esperado, e.forma)
    );
    console.log('\n=== Exemplos INCORRETOS (4) ===');
    EXEMPLOS.filter((e) => !e.esperado).forEach((e) =>
      imprimir(e.cadeia, e.esperado, e.forma)
    );
    const acertos = EXEMPLOS.filter((e) => testar(e.cadeia)[0] === e.esperado);
    console.log(
      `\nResultado: ${acertos.length}/${EXEMPLOS.length} ` +
        'exemplos com o resultado esperado.'
    );
  } else {
    args.forEach((c) => imprimir(c));
  }
}

module.exports = { LISTA_RE, testar };