///|
#derive(Eq, Debug)
pub struct JourneyConversion {
  journey : @journey.Journey?
  diagnostics : ReadOnlyArray[@diagrams.Diagnostic]
}

///|
pub extend JourneyConversion with Eq::{equal, not_equal}

///|
pub extend JourneyConversion with @debug.Debug::{to_repr}

///|
pub fn to_journey(
  doc : @journey_ast.Document,
  limits~ : @limits.JourneyLimits = @limits.JourneyLimits::new(),
  id~ : String = "journey",
) -> JourneyConversion {
  let model : @journey.Journey = {
    id,
    title: doc.title,
    sections: doc.sections,
  }
  let diagnostics = model.validate(
    tasks=limits.tasks,
    actors=limits.actors,
    sections=limits.sections,
  )
  {
    journey: if diagnostics.is_empty() {
      Some(model)
    } else {
      None
    },
    diagnostics,
  }
}

///|
fn read_journey(
  source : String,
  limits : @limits.JourneyLimits,
) -> DiagramReadResult {
  if source.length() > limits.source {
    return {
      tree: Unsupported(source),
      ast: None,
      diagnostics: [
        @diagrams.Diagnostic::error(
          "journey/source-limit", "Source limit exceeded",
        ),
      ],
    }
  }
  let tokens : Array[@journey_cst.Token] = []
  let sections : Array[@journey.Section] = []
  let mut tasks : Array[@journey.Task] = []
  let mut title = None
  let mut name = None
  let mut header = false
  let mut count = 0
  let mut people = 0
  let mut offset = 0
  let finish = () => {
    if name is Some(_) || !tasks.is_empty() {
      sections.push({ name, tasks: ReadOnlyArray::from_array(tasks), })
      tasks = []
    }
  }
  // Keep the unparsed tail as one token on failure, including its line endings.
  fn invalid(
    code : String,
    message : String,
    start : Int32,
    end : Int32,
  ) -> DiagramReadResult {
    tokens.push({ kind: Error, offset, text: source[offset:].to_owned(), })
    {
      tree: Journey(@journey_cst.Node::new(tokens[:])),
      ast: None,
      diagnostics: [
        @diagrams.Diagnostic::error(
          "journey/" + code,
          message,
          span=@positions.span(source, start, end),
        ),
      ],
    }
  }
  for raw in source.split("\n") {
    let end = offset + raw.length()
    let next = if end < source.length() { end + 1 } else { end }
    let line = raw.trim().to_owned()
    let mut kind : @journey_cst.TokenKind = Whitespace
    if line.has_prefix("%%") {
      kind = Comment
    } else if !line.is_empty() {
      if !header {
        guard line == "journey" else {
          return invalid("header", "Expected journey", offset, end)
        }
        header = true
        kind = Header
      } else if line.has_prefix("title ") || line.has_prefix("title\t") {
        guard title is None && name is None && count == 0 else {
          return invalid(
            "title", "Place one title before the sections", offset, end,
          )
        }
        title = Some(line[5:].trim().to_owned())
        kind = Title
      } else if line.has_prefix("section ") || line.has_prefix("section\t") {
        finish()
        if sections.length() >= limits.sections {
          return invalid("section-limit", "Section limit exceeded", offset, end)
        }
        name = Some(line[7:].trim().to_owned())
        kind = Section
      } else {
        if count >= limits.tasks {
          return invalid("task-limit", "Task limit exceeded", offset, end)
        }
        let fields = raw.split(":")
        guard fields.next() is Some(label) && !label.trim().is_empty() else {
          return invalid("task", "Expected a task label", offset, end)
        }
        guard fields.next() is Some(field) else {
          return invalid("score", "Expected a score", offset, end)
        }
        let score = match field.trim().to_owned() {
          "1" => 1
          "2" => 2
          "3" => 3
          "4" => 4
          "5" => 5
          _ => {
            let start = offset +
              label.length() +
              1 +
              field.length() -
              field.trim_start().length()
            return invalid(
              "score",
              "Expected an integer from 1 to 5",
              start,
              start + field.trim().length(),
            )
          }
        }
        let actors = []
        if fields.next() is Some(list) {
          let mut actor_start = offset + label.length() + field.length() + 2
          if fields.next() is Some(_) {
            let colon = actor_start + list.length()
            return invalid(
              "separator",
              "Unexpected colon in actor list",
              colon,
              colon + 1,
            )
          }
          for actor in list.split(",") {
            if people >= limits.actors {
              return invalid("actor-limit", "Actor limit exceeded", offset, end)
            }
            let person = actor.trim().to_owned()
            if person.is_empty() {
              return invalid(
                "actor",
                "Expected an actor name",
                actor_start,
                actor_start + actor.length(),
              )
            }
            actor_start += actor.length() + 1
            actors.push(person)
            people += 1
          }
        }
        tasks.push({
          label: label.trim().to_owned(),
          score,
          actors: ReadOnlyArray::from_array(actors),
        })
        kind = Task
        count += 1
      }
    }
    if next > offset {
      tokens.push({ kind, offset, text: source[offset:next].to_owned(), })
    }
    offset = next
  }
  finish()
  let doc : @journey_ast.Document = {
    title,
    sections: ReadOnlyArray::from_array(sections),
  }
  let result = to_journey(doc, limits~)
  {
    tree: Journey(@journey_cst.Node::new(tokens[:])),
    ast: if result.journey is Some(_) {
      Some(Journey(doc))
    } else {
      None
    },
    diagnostics: result.diagnostics,
  }
}

///|
fn print_journey(
  doc : @journey_ast.Document,
  limits : @limits.JourneyLimits,
) -> DiagramPrintResult {
  let result = to_journey(doc, limits~)
  if !result.diagnostics.is_empty() {
    return { output: None, diagnostics: result.diagnostics, }
  }
  // Reading trims fields and recognizes headings before task lines.
  // Reject an edit if reopening it would produce a different document.
  let padded = (s : String) => s.trim().length() != s.length()
  let unprintable = () => DiagramPrintResult::{
    output: None,
    diagnostics: [
      @diagrams.Diagnostic::error(
        "journey/separator", "Edited field cannot be represented in Mermaid without changing it",
      ),
    ],
  }
  if doc.title is Some(title) && padded(title) {
    return unprintable()
  }
  let out = StringBuilder()
  let mut left = limits.output
  let put = (s : String) => {
    if left < s.length() {
      left = -1
    } else {
      out.write_string(s)
      left -= s.length()
    }
  }
  put("journey\n")
  if doc.title is Some(title) {
    put("    title ")
    put(title)
    put("\n")
  }
  for section in doc.sections {
    if section.name is Some(name) {
      if padded(name) {
        return unprintable()
      }
      put("    section ")
      put(name)
      put("\n")
    }
    if section.name is None && section.tasks.is_empty() {
      return unprintable()
    }
    for task in section.tasks {
      if padded(task.label) ||
        task.label.contains(":") ||
        task.label.has_prefix("%%") ||
        task.label.has_prefix("section ") ||
        task.label.has_prefix("section\t") ||
        task.label.has_prefix("title ") ||
        task.label.has_prefix("title\t") ||
        task.actors
        .iter()
        .any(a => padded(a) || a.contains(",") || a.contains(":")) {
        return unprintable()
      }
      put("      ")
      put(task.label)
      put(": \{task.score}")
      for i, actor in task.actors {
        put(if i == 0 { ": " } else { ", " })
        put(actor)
      }
      put("\n")
    }
  }
  if left < 0 {
    return {
      output: None,
      diagnostics: [
        @diagrams.Diagnostic::error(
          "journey/output-limit", "Printed journey exceeds output limit",
        ),
      ],
    }
  }
  { output: Some(out.to_string()), diagnostics: [], }
}
