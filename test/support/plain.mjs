export function plainOption(option) {
  return { text: option.text, correct: option.correct };
}

export function plainQuestion(question) {
  return {
    type: question.type,
    stem: question.stem,
    options: question.options.map(plainOption),
    analysis: question.analysis,
    topic: question.topic
  };
}

export function plainBank(bank) {
  return { id: bank.id, name: bank.name, size: bank.size, isList: bank.isList };
}

export function plainItem(item) {
  return {
    question: plainQuestion(item.question),
    id: item.id,
    listIds: Array.from(item.listIds).sort(),
    saved: item.saved
  };
}

export function plainStudy(study) {
  if (study === null || study === undefined) {
    return study;
  }
  return {
    banks: study.banks.map(plainBank),
    bank: plainBank(study.bank),
    items: study.items.map(plainItem),
    position: study.position,
    answer: study.answer
  };
}
