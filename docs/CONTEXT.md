# Rails Upgrade Study

A deliberately old application taken forward one version at a time, to learn what goes wrong when an app falls far behind.

## Language

**Tag**:
The label chosen when starting a session. The code calls it `Project`.
_Avoid_: Task, category

**Session**:
One finished block of work or break. A work session has a tag and an optional description. A break is short or long.
_Avoid_: Task, pomodoro

**Step**:
One version change, kept on its own branch and stacked on the previous one. Either a Rails hop or a Ruby bump.

**Rails hop**:
A step that moves Rails to the next minor version, or to the next major where there is no further minor.
_Avoid_: Rails bump, jump

**Ruby bump**:
A step that moves Ruby to the next minor version, without changing Rails.
_Avoid_: Ruby hop

**Ruby target**:
The newest Ruby that both the current and the next Rails support, reached before the next Rails hop. Ruby never goes backwards.

**Upgrade notes**:
The key points of a single step, describing that step only.
