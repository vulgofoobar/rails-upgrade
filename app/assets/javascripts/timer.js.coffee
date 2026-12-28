#= require bell

ticker = null
sending = false
pageTitle = document.title

pad = (number) -> if number < 10 then "0#{number}" else "#{number}"

show = (seconds) ->
  time = "#{pad(Math.floor(seconds / 60))}:#{pad(seconds % 60)}"
  $("#clock").text time
  document.title = if ticker then "#{time} - #{pageTitle}" else pageTitle

fullTime = -> $("#pomodoro_session_minutes").val() * 60

# Browsers slow down the timers of background tabs to one tick a minute, but not
# those of a worker.
startTicking = (onTick) ->
  code = "setInterval(function() { postMessage(null); }, 250);"
  url = URL.createObjectURL new Blob([code], type: "application/javascript")
  ticker = new Worker(url)
  ticker.onmessage = onTick

stopTicking = ->
  ticker.terminate()
  ticker = null

# While the timer runs only Stop works. Leaving the page would lose the timer, so
# links lose their address, which also takes them out of the tab order.
lock = ->
  $("#modes input, #start").prop "disabled", true
  $("#stop").prop "disabled", false
  $("a[href]").each -> $(this).attr("data-href", $(this).attr("href")).removeAttr "href"

unlock = ->
  $("#modes input, #start").prop "disabled", false
  $("#stop").prop "disabled", true
  $("a[data-href]").each -> $(this).attr("href", $(this).attr("data-href")).removeAttr "data-href"

# Copies the chosen mode into the fields that are sent. Breaks have no tag or
# description.
chooseMode = ->
  mode = $("#modes input:checked")
  isWork = mode.data("kind") is "work"
  $("#pomodoro_session_kind").val mode.data("kind")
  $("#pomodoro_session_minutes").val mode.data("minutes")
  $("#work_fields").toggle(isWork).find(":input").prop "disabled", not isWork
  show fullTime()

start = (onFinish) ->
  return if ticker or sending
  $("#timer_error").text ""
  lock()
  Bell.prepare()
  endsAt = Date.now() + fullTime() * 1000
  startTicking ->
    return unless ticker
    left = Math.max 0, Math.round((endsAt - Date.now()) / 1000)
    show left
    onFinish() if left is 0
  show fullTime()

$ ->
  form = $("#new_pomodoro_session")
  $("#modes").on "change", "input", chooseMode

  # Submitting the form starts the timer. It is only sent, by jquery_ujs, once
  # the time is up.
  form.on "submit", ->
    return true if sending
    start ->
      stopTicking()
      show 0
      $("#stop").prop "disabled", true
      sending = true
      form.submit()
      Bell.ring()
    false

  form.on "ajax:success", ->
    $("#pomodoro_session_description").val ""

  form.on "ajax:error", ->
    $("#timer_error").text "The session could not be saved."

  # Unlocking only now keeps a click on a link from cancelling the save.
  form.on "ajax:complete", ->
    sending = false
    unlock()
    show fullTime()

  $("#stop").on "click", ->
    stopTicking()
    unlock()
    show fullTime()
