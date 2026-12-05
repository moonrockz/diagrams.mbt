///|
/// Consumer-defined types for an execution session. The library sees them only
/// through its type parameters.
#derive(Eq, Debug)
struct Task {
  name : String
  route : String
  guard_text : String
}

///|
#derive(Eq, Debug)
struct Job {
  task : String
  route : String
  label : String
}

///|
#derive(Eq, Debug)
enum Note {
  Started(String)
  Finished(String, String)
  Broke(String, @decision.Failure)
}

///|
#derive(Eq, Debug)
struct Board {
  started : Array[String]
  finished : Array[String]
  broken : Array[(String, @decision.Failure)]
}

///|
type Runner = @decision.Session[Task, Note, Board, Job, String]

///|
fn task(name : String, route? : String, guard_text? : String) -> Task {
  { name, route: route.unwrap_or(name), guard_text: guard_text.unwrap_or(""), }
}

///|
fn board(
  decisions : Ref[Int32],
) -> @decision.Decider[@decision.Signal[Task, Job, String], Note, Board] {
  @decision.Decider::new(
    { started: [], finished: [], broken: [], },
    (signal, _) => {
      decisions.val += 1
      match signal {
        Activation(task) => [Started(task.name)]
        Success(request, value) => [Finished(request.action.task, value)]
        Failure(request, failure) => [Broke(request.action.task, failure)]
      }
    },
    (state, note) => {
      match note {
        Started(name) => { ..state, started: [..state.started, name], }
        Finished(name, _) => { ..state, finished: [..state.finished, name], }
        Broke(name, failure) =>
          { ..state, broken: [..state.broken, (name, failure)], }
      }
    },
  )
}

///|
/// The registered action policy: one request per activation, carrying the
/// task's text unchanged.
fn jobs(task : Task, _ : Board) -> Array[Job] {
  [{ task: task.name, route: task.route, label: task.guard_text, }]
}

///|
fn route(job : Job) -> String {
  job.route
}

///|
fn request_of(
  transitions : ReadOnlyArray[@decision.Transition[Task, Note, Job, String]],
) -> @decision.RequestId {
  for transition in transitions {
    if transition is Applied(_, records) {
      for record in records {
        if record is Requested(request) {
          return request.id
        }
      }
    }
  }
  abort("no request")
}

///|
test "explicit task activation records the request and waits for completion" {
  let decisions = Ref(0)
  let session : Runner = @decision.Session::new(board(decisions), actions=jobs)
  let activated = session.activate(task("review"))
  assert_eq(activated.length(), 1)
  guard activated[0] is Applied(Activate(_), records) else {
    fail("activation was not applied")
  }
  guard records.length() == 3 &&
    records[0] is Activated({ name: "review", .. }) &&
    records[1] is Emitted(Started("review")) &&
    records[2] is Requested({ id, action: { task: "review", .. }, }) else {
    fail("unexpected activation records")
  }
  assert_eq(id.ordinal(), 0)
  assert_true(id.session() == session.id())
  // The default policy waits: nothing completes or progresses by itself.
  assert_eq(session.snapshot().pending.length(), 1)
  assert_eq(session.snapshot().state.finished, [])
  assert_eq(session.status(), Open)
  assert_eq(session.steps(), 0)
  let completed = session.complete(id, Succeeded("approved"))
  guard completed is [Applied(Complete(_, _), records)] &&
    records
    is [
      Completed(_, Succeeded("approved")),
      Emitted(Finished("review", "approved")),
    ] else {
    fail("completion was not applied")
  }
  assert_eq(session.snapshot().pending.length(), 0)
  assert_eq(session.snapshot().state.finished, ["review"])
  // A deferring handler also leaves the request waiting for completion input.
  let deferred : Runner = @decision.Session::new(
    board(Ref(0)),
    actions=jobs,
    dispatcher=@decision.Dispatcher::new(route, [("later", _ => Deferred)]),
  )
  ignore(deferred.activate(task("ship", route="later")))
  assert_eq(deferred.snapshot().pending.length(), 1)
  assert_eq(deferred.log().length(), 3)
}

///|
test "source with executable text stays inert data" {
  let code = "${process.exit(1)}; eval(\"rm -rf /\")"
  let calls = Ref(0)
  let session : Runner = @decision.Session::new(
    board(Ref(0)),
    actions=jobs,
    dispatcher=@decision.Dispatcher::new(route, [
      (
        "record",
        request => {
          calls.val += 1
          Done(request.action.label)
        },
      ),
    ]),
  )
  ignore(session.activate(task(code, route="record", guard_text=code)))
  // The only handler that ran is the registered one; it received the text as data.
  assert_eq(calls.val, 1)
  assert_eq(session.snapshot().state.started, [code])
  assert_eq(session.snapshot().state.finished, [code])
  guard session.log().iter().find_first(r => r is Completed(_, _))
    is Some(Completed({ action, .. }, Succeeded(value))) else {
    fail("no completion")
  }
  assert_eq(action.label, code)
  assert_eq(value, code)
  // Text that names an unregistered route is never interpreted either.
  ignore(session.activate(task("x", route=code, guard_text=code)))
  assert_eq(calls.val, 1)
  assert_eq(session.snapshot().state.broken, [("x", MissingHandler(code))])
}

///|
test "handler failure is correlated, distinct from a missing handler, and not retried" {
  let calls = Ref(0)
  let session : Runner = @decision.Session::new(
    board(Ref(0)),
    actions=jobs,
    dispatcher=@decision.Dispatcher::new(route, [
      (
        "flaky",
        _ => {
          calls.val += 1
          fail("disk full")
        },
      ),
    ]),
  )
  let transitions = session.activate(task("build", route="flaky"))
  let id = request_of(transitions)
  assert_eq(calls.val, 1)
  guard transitions
    is [_, Applied(Complete(target, Failed(HandlerFailed(message))), _)] else {
    fail("no correlated failure input")
  }
  assert_true(target == id)
  assert_true(message.contains("disk full"))
  assert_eq(session.snapshot().pending.length(), 0)
  // A missing handler has its own outcome.
  ignore(session.activate(task("deploy", route="absent")))
  assert_eq(calls.val, 1)
  let broken = session.snapshot().state.broken
  assert_eq(broken.length(), 2)
  assert_true(broken[0] is ("build", HandlerFailed(_)))
  assert_eq(broken[1], ("deploy", MissingHandler("absent")))
}

///|
test "late, foreign and duplicate completion is rejected without a transition" {
  let decisions = Ref(0)
  let first : Runner = @decision.Session::new(board(decisions), actions=jobs)
  let second : Runner = @decision.Session::new(board(decisions), actions=jobs)
  let a = request_of(first.activate(task("a")))
  let b = request_of(second.activate(task("b")))
  ignore(first.activate(task("c")))
  assert_eq(first.complete(a, Succeeded("done")).length(), 1)
  let check = (session : Runner, input, expected : @decision.Rejection) => {
    let before = session.snapshot()
    let log = session.log().length()
    let count = decisions.val
    let transitions = session.submit(input)
    guard transitions is [Rejected(_, rejection)] else {
      fail("input was not rejected")
    }
    assert_true(rejection == expected)
    assert_true(session.snapshot() == before)
    assert_eq(session.log().length(), log)
    assert_eq(decisions.val, count)
  }
  // Duplicate completion of an already completed request.
  check(first, Complete(a, Succeeded("again")), Duplicate(a))
  check(first, Complete(a, Failed(HandlerFailed("late"))), Duplicate(a))
  // Completion with another session's request identity.
  check(first, Complete(b, Succeeded("foreign")), Foreign(b))
  // Completion after the session is closed.
  let c = first.snapshot().pending[0].id
  ignore(first.stop())
  check(first, Complete(c, Succeeded("late")), Closed)
  check(first, Activate(task("d")), Closed)
  check(first, Stop, Closed)
  assert_eq(first.status(), Stopped)
}

///|
test "independent sessions isolate state" {
  let first : Runner = @decision.Session::new(
    board(Ref(0)),
    actions=jobs,
    label="same",
  )
  let second : Runner = @decision.Session::new(
    board(Ref(0)),
    actions=jobs,
    label="same",
  )
  assert_true(first.id() != second.id())
  assert_eq(first.id().label(), second.id().label())
  let a = request_of(first.activate(task("a")))
  ignore(first.complete(a, Succeeded("ok")))
  ignore(first.stop())
  assert_eq(second.status(), Open)
  assert_eq(second.log().length(), 0)
  assert_eq(second.snapshot().state.started, [])
  // Request ordinals are session-local.
  let b = request_of(second.activate(task("b")))
  assert_eq(b.ordinal(), 0)
  assert_eq(a.ordinal(), 0)
  assert_true(a != b)
}

///|
test "a reentrant handler submission queues behind the current transition" {
  let holder : Ref[Runner?] = Ref(None)
  let observed = []
  let dispatcher = @decision.Dispatcher::new(route, [
    (
      "nested",
      request => {
        guard holder.val is Some(session) else { fail("no session") }
        // The activation's whole fold is committed before dispatch.
        observed.push(session.log().length())
        let nested = session.activate(task("inner", route="slow"))
        observed.push(nested.length())
        observed.push(session.log().length())
        Done(request.action.task)
      },
    ),
    ("slow", _ => Deferred),
  ])
  let session : Runner = @decision.Session::new(
    board(Ref(0)),
    actions=jobs,
    dispatcher~,
  )
  holder.val = Some(session)
  let transitions = session.activate(task("outer", route="nested"))
  assert_eq(observed, [3, 0, 3])
  guard transitions
    is [
      Applied(Activate({ name: "outer", .. }), _),
      Applied(Activate({ name: "inner", .. }), _),
      Applied(Complete(_, Succeeded("outer")), _),
    ] else {
    fail("unexpected transition order")
  }
  assert_eq(session.snapshot().state.started, ["outer", "inner"])
  assert_eq(session.snapshot().state.finished, ["outer"])
}

///|
test "a cyclic progression policy is terminated by the step limit" {
  let calls = Ref(0)
  let session : Runner = @decision.Session::new(
    board(Ref(0)),
    actions=jobs,
    // After each completion, activate the other task of the cycle a -> b -> a.
    progression=(_, records) => {
      let next = []
      for record in records {
        if record is Completed({ action, .. }, _) {
          next.push(
            task(if action.task == "a" { "b" } else { "a" }, route="run"),
          )
        }
      }
      next
    },
    dispatcher=@decision.Dispatcher::new(route, [
      (
        "run",
        _ => {
          calls.val += 1
          Done("ok")
        },
      ),
    ]),
    limits=@decision.Limits::new(steps=4),
  )
  let transitions = session.activate(task("a", route="run"))
  assert_eq(session.status(), Exhausted(Steps))
  assert_eq(session.steps(), 4)
  // One initial activation and four progression steps were dispatched.
  assert_eq(calls.val, 5)
  assert_eq(session.snapshot().state.started, ["a", "b", "a", "b", "a"])
  assert_eq(transitions.length(), 10)
  guard session.activate(task("a", route="run")) is [Rejected(_, Closed)] else {
    fail("exhausted session accepted input")
  }
  assert_eq(calls.val, 5)
}

///|
test "stop halts dispatch, rejects late completion and does not undo dispatched work" {
  let calls = Ref(0)
  let session : Runner = @decision.Session::new(
    board(Ref(0)),
    actions=jobs,
    dispatcher=@decision.Dispatcher::new(route, [
      (
        "remote",
        _ => {
          calls.val += 1
          Deferred
        },
      ),
    ]),
  )
  let id = request_of(session.activate(task("upload", route="remote")))
  assert_eq(calls.val, 1)
  guard session.stop() is [Applied(Stop, [Stopped])] else {
    fail("stop was not applied")
  }
  assert_eq(session.status(), Stopped)
  // The dispatched request is still reported as pending: stop did not undo it.
  assert_eq(session.snapshot().pending.length(), 1)
  assert_true(session.snapshot().stopped)
  guard session.complete(id, Succeeded("late")) is [Rejected(_, Closed)] else {
    fail("late completion accepted")
  }
  guard session.activate(task("upload", route="remote"))
    is [Rejected(_, Closed)] else {
    fail("activation after stop accepted")
  }
  assert_eq(calls.val, 1)
  assert_eq(session.snapshot().state.finished, [])
}

///|
test "queue and event limits exhaust the session with distinct outcomes" {
  let events : Runner = @decision.Session::new(
    board(Ref(0)),
    actions=jobs,
    limits=@decision.Limits::new(events=4),
  )
  ignore(events.activate(task("a")))
  assert_eq(events.log().length(), 3)
  // The next activation would add three more records.
  guard events.activate(task("b")) is [Rejected(_, LimitReached(Events))] else {
    fail("event limit not reached")
  }
  assert_eq(events.status(), Exhausted(Events))
  assert_eq(events.log().length(), 3)
  let holder : Ref[Runner?] = Ref(None)
  let rejected = []
  let queue : Runner = @decision.Session::new(
    board(Ref(0)),
    actions=jobs,
    dispatcher=@decision.Dispatcher::new(route, [
      (
        "burst",
        _ => {
          guard holder.val is Some(session) else { fail("no session") }
          for i in 0..<3 {
            for t in session.activate(task("n\{i}", route="idle")) {
              rejected.push(t)
            }
          }
          Deferred
        },
      ),
    ]),
    limits=@decision.Limits::new(queued=2),
  )
  holder.val = Some(queue)
  let transitions = queue.activate(task("burst"))
  assert_eq(rejected.length(), 1)
  assert_true(rejected[0] is Rejected(_, LimitReached(Queue)))
  assert_eq(queue.status(), Exhausted(Queue))
  // Inputs queued before exhaustion are rejected as closed, never dispatched.
  guard transitions is [Applied(_, _), Rejected(_, Closed), Rejected(_, Closed)] else {
    fail("queued inputs were processed after exhaustion")
  }
}

///|
test "replaying a completed run reconstructs state without decisions or handlers" {
  let decisions = Ref(0)
  let calls = Ref(0)
  let session : Runner = @decision.Session::new(
    board(decisions),
    actions=jobs,
    dispatcher=@decision.Dispatcher::new(route, [
      (
        "ok",
        _ => {
          calls.val += 1
          Done("ok")
        },
      ),
      ("later", _ => Deferred),
    ]),
  )
  ignore(session.activate(task("first", route="ok")))
  let later = request_of(session.activate(task("second", route="later")))
  ignore(session.complete(later, Failed(HandlerFailed("timeout"))))
  ignore(session.activate(task("third", route="later")))
  let records = session.log()
  assert_true(records.iter().any(r => r is Activated(_)))
  assert_true(records.iter().any(r => r is Requested(_)))
  assert_true(records.iter().any(r => r is Completed(_, _)))
  let decided = decisions.val
  let handled = calls.val
  let replayed = session.replay(records.iter().to_array())
  assert_true(replayed == session.snapshot())
  assert_eq(replayed.pending.length(), 1)
  assert_eq(decisions.val, decided)
  assert_eq(calls.val, handled)
}

///|
/// The example of docs/guides/decisions-and-execution.md.
test "guide: the default policy waits for explicit completion" {
  let decider : @decision.Decider[
    @decision.Signal[String, String, Int32],
    String,
    Array[String],
  ] = @decision.Decider::new(
    [],
    (signal, _) => {
      match signal {
        Activation(task) => ["started \{task}"]
        Success(request, code) => ["\{request.action} exited \{code}"]
        Failure(request, _) => ["\{request.action} failed"]
      }
    },
    (log, line) => [..log, line],
  )
  let session = @decision.Session::new(decider, actions=(task, _) => {
    ["run \{task}"]
  })
  guard session.activate("build") is [Applied(_, [_, _, Requested(request)])] else {
    fail("no request")
  }
  // Nothing progresses: the caller performs the action and reports back.
  assert_eq(session.snapshot().pending.length(), 1)
  ignore(session.complete(request.id, Succeeded(0)))
  assert_eq(session.snapshot().state, ["started build", "run build exited 0"])
  // A second completion of the same request is rejected without a transition.
  guard session.complete(request.id, Succeeded(0))
    is [Rejected(_, Duplicate(_))] else {
    fail("duplicate completion accepted")
  }
  assert_true(
    session.replay(session.log().iter().to_array()) == session.snapshot(),
  )
}
