// ================================================
// File: frontend/src/utils/panelCondition.js
// Description: Safe evaluator for metadata-driven Cartable Panel conditions
// Author: MHKolahi@gmail.com
// In collaboration with GPT4 Chat Assistant: Bahram
// ================================================

const TOKEN_PATTERN = /\\s+|(?:>=|<=|<>|!=|=|>|<)|[()]|'(?:''|[^'])*'|(?:\\d+(?:\\.\\d*)?|\\.\\d+)(?:[eE][+-]?\\d+)?|[A-Za-z_][A-Za-z0-9_$]*/gy

function tokenize(source) {
  const tokens = []
  let offset = 0

  while (offset < source.length) {
    TOKEN_PATTERN.lastIndex = offset
    const match = TOKEN_PATTERN.exec(source)
    if (!match || match.index !== offset) {
      throw new Error(`Invalid token at position ${offset}`)
    }

    const raw = match[0]
    offset = TOKEN_PATTERN.lastIndex
    if (!/^\\s+$/.test(raw)) tokens.push(raw)
  }

  return tokens
}

function resolvePrimary(token, record) {
  if (token === undefined) throw new Error('Expected an expression')
  if (token.startsWith("'")) return token.slice(1, -1).replace(/''/g, "'")
  if (/^(?:\\d|\\.)/.test(token)) return Number(token)

  const keyword = token.toUpperCase()
  if (keyword === 'TRUE') return true
  if (keyword === 'FALSE') return false
  if (keyword === 'NULL') return null

  if (Object.prototype.hasOwnProperty.call(record, token)) return record[token]
  throw new Error(`Unknown field: ${token}`)
}

function parseExpression(source, record) {
  const tokens = tokenize(source)
  let index = 0

  const peek = () => tokens[index]
  const consume = () => tokens[index++]
  const acceptKeyword = keyword => {
    if (peek()?.toUpperCase() === keyword) {
      consume()
      return true
    }
    return false
  }

  function primary() {
    if (peek() === '(') {
      consume()
      const value = parseOr()
      if (consume() !== ')') throw new Error('Missing closing parenthesis')
      return value
    }
    return resolvePrimary(consume(), record)
  }

  function comparison() {
    const left = primary()

    if (acceptKeyword('IS')) {
      const not = acceptKeyword('NOT')
      if (!acceptKeyword('NULL')) throw new Error('IS supports only NULL')
      return not ? left !== null && left !== undefined : left === null || left === undefined
    }

    const operator = peek()
    if (!['=', '!=', '<>', '>', '>=', '<', '<='].includes(operator)) return left
    consume()
    const right = primary()

    if (left === null || left === undefined || right === null || right === undefined) return null
    if (typeof left !== typeof right) return false
    if (!['number', 'string', 'boolean'].includes(typeof left)) return false

    switch (operator) {
      case '=': return left === right
      case '!=':
      case '<>': return left !== right
      case '>': return left > right
      case '>=': return left >= right
      case '<': return left < right
      case '<=': return left <= right
      default: return false
    }
  }

  function parseNot() {
    if (acceptKeyword('NOT')) {
      const value = parseNot()
      return value === null ? null : !Boolean(value)
    }
    return comparison()
  }

  function parseAnd() {
    let value = parseNot()
    while (acceptKeyword('AND')) {
      const right = parseNot()
      if (value === false || right === false) value = false
      else if (value === null || right === null || value === undefined || right === undefined) value = null
      else value = Boolean(value) && Boolean(right)
    }
    return value
  }

  function parseOr() {
    let value = parseAnd()
    while (acceptKeyword('OR')) {
      const right = parseAnd()
      if (value === true || right === true) value = true
      else if (value === null || right === null || value === undefined || right === undefined) value = null
      else value = Boolean(value) || Boolean(right)
    }
    return value
  }

  const result = parseOr()
  if (index !== tokens.length) throw new Error(`Unexpected token: ${peek()}`)
  return result
}

export function evaluatePanelCondition(condition, selectedRecord) {
  if (condition === null || condition === undefined || String(condition).trim() === '') {
    return true
  }

  if (
    !selectedRecord ||
    typeof selectedRecord !== 'object' ||
    Array.isArray(selectedRecord)
  ) {
    return false
  }

  try {
    return parseExpression(String(condition), selectedRecord) === true
  } catch (error) {
    console.error('[ContextPanel] Invalid panel condition; panel remains disabled.', {
      condition,
      message: error?.message || String(error)
    })
    return false
  }
}

// Supported grammar: comparisons, AND/OR/NOT, parentheses, string/numeric/boolean
// literals, NULL, IS NULL, and IS NOT NULL. Expressions are parsed as data;
// arbitrary SQL, functions, arithmetic, and code execution are not supported.
