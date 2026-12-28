# Pomodoro: a Rails upgrade study

> [!tip] Rails n Ruby versions
> This branch: Rails 3.2.22.5, Ruby 1.9.3-p551 (starting point).

A small pomodoro timer, written the way a Rails 3.2 app was, to be upgraded one
step per branch up to Rails 8.0. Each branch's README describes only its own step.
Terms are defined in [CONTEXT.md](docs/CONTEXT.md).

Study code only, do not deploy it: there is no login, the JSON API is open and
skips CSRF protection.

## Setup

### Init docker

Docker runs the app in a container: a small, separate computer with the right old
Ruby already installed. Colima must be running (`colima start`).

```bash
docker context use colima
```

### Build

Creates the image, the template the containers start from. Needed the first time
and whenever the `Dockerfile` changes. It compiles Ruby, so it takes a while.

```bash
docker build --platform linux/amd64 -t pomodoro:ruby-1.9.3 .
```

### Create alias

A shortcut, so the next commands stay short. It lasts until you close the
terminal. Create it from the project folder.

```bash
alias app='docker run --rm --platform linux/amd64 -v "$PWD":/app -v pomodoro-bundle-1.9.3:/bundle'
```

### Create .env

Holds the key that signs the cookies. Git ignores this file, so the key stays on
your computer. `.env.example` shows what goes in it. Needed once.

```bash
echo "SECRET_TOKEN=$(openssl rand -hex 64)" > .env
```

### Run check script and tests

Runs all the tests, checks the 80% coverage, compiles the assets and opens each
main page once.

```bash
app pomodoro:ruby-1.9.3 script/check
```

There are two test suites:

- `test/unit`, `test/functional`, `test/integration`: the Rails tests, with 80% coverage.
- `test/javascript`: the timer page in a simulated browser (jsdom), talking to a
  real test server. It does not depend on the Rails version, so it can stay the
  same on every branch. The clock and the sound are fake: nothing checks how the
  bell sounds.

### Add sample data (optional)

Adds four tags and a week of sessions. It does nothing if you already have
sessions, and reuses tags with the same names.
The first command installs the gems.

```bash
app pomodoro:ruby-1.9.3 bash -c "bundle install --quiet && bundle exec rake db:migrate db:seed"
```

### Run it

Starts the web server and the background worker. Open <http://localhost:3000>,
and press Ctrl+C to stop.

```bash
app -it -p 3000:3000 pomodoro:ruby-1.9.3 script/dev
```

This also lets other devices on your network open the app, which has no login. To
allow only this computer, use `-p 127.0.0.1:3000:3000`.

## Features and the 3.2 idioms they rely on

An *idiom* is the usual way of writing something. The ones below were normal in
Rails 3.2 and were changed or removed later, so each is a job for an upgrade step.

| Feature | Idiom an upgrade will have to deal with |
|---|---|
| Models | `attr_accessible`, `find_or_initialize_by_day`, `find_or_create_by_name` |
| Scopes and associations | scopes without lambdas, `has_many :conditions` |
| Session observer and `delayed_job` summary | Active Record observers |
| Cached summary page | `caches_page` and a sweeper |
| Controllers | `before_filter`, `respond_with` |
| Routes and views | `match` without a verb, `link_to :confirm` |
| Tag images | Paperclip |
| Front end | Sprockets, jQuery, CoffeeScript, `remote: true` |
| Mailers (not in this app) | `.deliver` |

### 1. Models: saving and finding data

**In the app:** you type a tag name and click Save.

**`attr_accessible`** is a guest list. It names the details a form may fill in:

```ruby
class Project < ActiveRecord::Base
  attr_accessible :name, :image
end

Project.new(:name => "Writing")          # fine, name is on the list
Project.new(:created_at => 1.year.ago)   # refused with an error, created_at is not
```

Without it, someone could send extra details your form never showed, and change
things they shouldn't.

**`find_or_initialize_by_day`** means "find the row for this day, or prepare a new
one". Rails sees `_by_day` in the name and works out which column to search:

```ruby
summary = find_or_initialize_by_day(day)
```

**`find_or_create_by_name`** does the same with the name, but also saves the new
row. The sample data uses it, so a tag you already have is reused, not duplicated:

```ruby
Project.find_or_create_by_name("Reading")   # creates the tag
Project.find_or_create_by_name("Reading")   # finds the same tag
```

**What changes:** in Rails 4.0 the guest list moves from the model to the
controller ("strong parameters"). The other two become
`find_or_initialize_by(:day => day)` and `find_or_create_by(:name => name)`: the old
names give a warning in 4.0 and stop working in 4.1.

### 2. Scopes and associations: saved searches and links between tables

**In the app:** the Tags page shows the minutes worked for each tag.

A **scope** is a search with a name, so you don't repeat it:

```ruby
scope :work, where(:kind => "work")

PomodoroSession.work   # every work session, no breaks
```

An **association** says how two tables are linked. This one says "a tag has many
sessions, and here I only want the work ones":

```ruby
has_many :work_sessions, :class_name => "PomodoroSession", :conditions => { :kind => "work" }

project.work_sessions   # the work sessions of one tag
```

**What changes:** Rails 4.1 stops accepting both. The search must go inside
`-> { }`, called a *lambda*: instructions to run later, each time they are needed.

```ruby
scope :work, -> { where(:kind => "work") }
```

This matters for searches about time. Written the old way, "sessions since
yesterday" is worked out once, when the app starts, and "yesterday" then goes stale.

### 3. Observer and background job: doing something after a save

**In the app:** a session ends, and shortly after the Summary page has new totals.

An **observer** watches a model and reacts. This one says "whenever a session is
saved, add a job to the to-do list":

```ruby
class PomodoroSessionObserver < ActiveRecord::Observer
  def after_save(session)
    Delayed::Job.enqueue(SummaryJob.new(session.finished_at.to_date))
  end
end
```

The to-do list belongs to the **`delayed_job`** gem. A second program, the worker,
does the jobs, so you don't wait for them.

**What changes:** Rails 4.0 removes observers. You either add the `rails-observers`
gem or move the code into the model, as `after_save`.

### 4. Cached summary page: keeping a ready-made copy

**In the app:** the Summary page. In production, only the first visit builds it.

**`caches_page`** saves the finished page as a file. Later visitors get the file,
and Rails does no work:

```ruby
class SummariesController < ApplicationController
  caches_page :show
end
```

The danger is an old copy. If you rename the tag "Writing" to "Blog", the saved
page still says "Writing". A **sweeper** throws the copy away when a tag changes:

```ruby
class SummarySweeper < ActionController::Caching::Sweeper
  observe Project

  def after_save(project)
    expire_page(summary_path)
  end
end
```

You won't see this with `script/dev`, where caching is off.

**What changes:** Rails 4.0 moves both into gems, `actionpack-page_caching` and
`rails-observers`.

### 5. Controllers: answering a request

**In the app:** you open a tag, or another program asks for your sessions.

**`before_filter`** runs a step before the page's own code. Showing, editing and
deleting a tag all start by finding it, so that is written once:

```ruby
before_filter :find_project, :only => [:show, :edit, :update, :destroy]
```

**`respond_with`** means "answer in the format they asked for". The app uses it for
its API, the addresses made for programs instead of people. They answer in JSON, a
plain text format:

```ruby
respond_to :json

def index
  respond_with PomodoroSession.newest_first
end
```

Try it while the app is running:

```bash
curl http://localhost:3000/api/pomodoro_sessions.json
```

**What changes:** `respond_with` moves to the `responders` gem in Rails 4.2.
`before_filter` is renamed `before_action`, and the old name stops working in 5.1.

### 6. Routes and views: addresses and links

**In the app:** you visit `/summary`, or click Delete on a tag and are asked
whether you are sure.

**`match`** connects an address to a controller. This one means "for `/summary`,
use the `show` part of the summaries controller":

```ruby
match "/summary" => "summaries#show", :as => :summary
```

Browsers make different kinds of request: GET to read a page, POST to send data.
This line doesn't say which, so it accepts all of them. That is risky, because an
address meant for sending data could then be triggered by a simple link.

**`:confirm`** shows the "are you sure?" box before following a link:

```erb
<%= link_to "Delete", @project, :method => :delete, :confirm => "Delete this tag?" %>
```

**What changes:** Rails 4.0 refuses a `match` that doesn't name the kind of request,
so it becomes `get "/summary" => ...`. In 4.1, `:confirm` must be written
`:data => { :confirm => "..." }`.

### 7. Tag images: uploading files

**In the app:** you add a picture to a tag, and it appears on the Tags page.

The **Paperclip** gem does the work. It stores the picture as a file and keeps its
name, type and size in the database:

```ruby
has_attached_file :image
validates_attachment_size :image, :less_than => 5.megabytes
```

```erb
<%= image_tag project.image.url %>
```

The first line says "a tag has an image", the second refuses files of 5 MB or more,
and the last one shows the picture on the page.

**What changes:** Paperclip is no longer maintained. Rails 5.2 brings its own
replacement, Active Storage. Moving means changing the code and also moving the
files already uploaded.

### 8. Front end: what runs in the browser

**In the app:** the countdown, and the session list that updates without the page
reloading.

- **JavaScript** is the language browsers run. **CoffeeScript** is a shorter way
  of writing it, translated into JavaScript before it reaches the browser.
- **jQuery** is a library that makes it easy to find and change parts of a page.
- **Sprockets** joins all the script files into one, so the page loads faster.

This CoffeeScript line uses jQuery to find the clock and change its text:

```coffee
$("#clock").text time
```

**`:remote => true`** sends a form in the background, without leaving the page:

```erb
<%= form_for PomodoroSession.new, :remote => true do |f| %>
```

Rails answers with a bit of JavaScript that replaces the session list.

**What changes:** nothing breaks at one single step. New Rails apps gradually
stopped using all of these: Rails 7.0 uses Turbo to update pages, and 8.0 replaces
Sprockets with Propshaft.

### 9. Mailers: sending email

This app sends no email, but many apps do, and these are the big changes:

- **4.2:** `.deliver` becomes `.deliver_now`, or `.deliver_later` to send from a
  background job. The old name stops working in 5.0.

  ```ruby
  ReportMailer.weekly(user).deliver         # 3.2
  ReportMailer.weekly(user).deliver_later   # 4.2 and later
  ```
- **5.0:** new apps get an `ApplicationMailer`, a parent class for all mailers.
- **6.0 and 6.1:** the job behind `deliver_later` is replaced by
  `ActionMailer::MailDeliveryJob`, and 6.1 removes the old one. Emails still waiting
  in the queue from before the upgrade can fail, so let the queue empty first.

## Problems hit while building on an old stack

- **Images:** current Docker refuses the official Ruby 1.9.3 and 2.0 images
  (`media type ... manifest.v1+prettyjws is no longer supported`), so the
  `Dockerfile` compiles Ruby on Debian 8.
- **Gems:** newer releases install on 1.9.3 and then fail. `gem install rails`
  stops at `concurrent-ruby requires Ruby version >= 2.3`, and `logger` and
  `execjs` raised syntax errors at load time. The `Gemfile` pins the old releases.
- **`caches_page`:** it does nothing if caching is off when the controller class
  loads, so the test environment turns caching on at boot.
- **`text_field` width:** `:maxlength => 255` also sets `size="255"` unless `:size`
  is given, which stretched the description field across the page.
- **Fragment caching:** cache keys have one-second resolution, so two edits within
  a second can show stale content.

## Deprecation warnings

Everything the console prints on this branch, from the tests, `assets:precompile`,
the server, the Rails console and rake tasks:

- **Sass**, whenever the app loads. It goes away with the move to Ruby 2.0.

  ```text
  DEPRECATION WARNING:
  Sass 3.5 will no longer support Ruby 1.9.3.
  Please upgrade to Ruby 2.0.0 or greater as soon as possible.
  ```

- **I18n**, once, the first time a text is translated (in the tests and the server).
  A later version will raise an error for a language the app has no texts for.
  Setting `I18n.enforce_available_locales` to `true` or `false` silences it.

  ```text
  [deprecated] I18n.enforce_available_locales will default to true in the future. If you really want to skip validation of your locale you can set I18n.enforce_available_locales = false to avoid this message.
  ```

Rails 3.2 itself prints none, although every idiom in the table above changes later.
**A quiet console doesn't mean the app is ready to upgrade.**

## TIL

Things this version does that a later one stops doing:

- **`Project.all` returns a plain list (`Array`).** It loads every row at once, so
  you can't add `.where` or `.order` after it. From Rails 4.0 it returns a query that
  you can keep building on.
- **A form can't set `id`, and nobody tells you.** `Project.new(:created_at => ...)`
  raises an error here, but `Project.new(:id => 99)` just ignores the `id`. This
  protection leaves the model in 4.0, so `Project.new(:id => 99)` then sets it.
- **Cached pieces of a page don't notice template changes.** The key for a session
  in History is `views/pomodoro_sessions/1-20261228000454/`: the record and when it
  changed, nothing about the template. Change the HTML and the old version is still
  shown. Rails 4.0 adds a fingerprint of the template to the key.
- **`belongs_to` accepts nothing at all.** Breaks have no tag, and they save fine.
  With the Rails 5.0 defaults, the linked record becomes required, so breaks would
  stop saving until the line says `:optional => true`.
- **Migrations don't say which Rails they were written for.**
  `class CreateSettings < ActiveRecord::Migration` raises an error from Rails 5.1,
  which wants `ActiveRecord::Migration[4.2]`. Even old migrations need the edit.

<div align="right">
<pre>
⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⢀⣀⣤⣤⣤⣤⣤⣤⣤⣤⣤⣤⣄⡀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀
⠀⠀⠀⠀⠀⠀⢀⣠⣴⣿⣿⠿⠛⠛⠉⠉⠈⠉⠉⠙⠛⠛⠿⢿⣿⣶⣄⡀⠀⠀⠀⠀⠀⠀
⠀⠀⠀⠀⢀⣴⣿⣿⠟⠉⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠈⠙⠻⣿⣦⡀⠀⠀⠀⠀
⠀⠀⠀⣠⣿⡿⠋⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠙⣿⣦⠀⠀⠀
⠀⠀⣼⣿⠿⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠘⣿⣇⠀⠀
⣴⣿⠟⠁⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠘⢿⣦⡀
⢿⣯⣀⠀⠀⠀⠀⠀⠀⠀⠈⠁⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠘⠂⠀⠀⠀⠀⠀⠀⠀⢻⣷
⠀⠙⠻⣿⣷⣄⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⣠⣶⡿⠟⠃
⠀⠀⠀⠈⢿⣿⣦⣄⠀⠀⠀⠀⠀⠀⣀⡀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⢀⣴⣿⠟⠀⠀⠀
⠀⠀⠀⠀⠀⠙⠿⣿⣷⣦⣄⡀⠀⠐⠛⠿⣶⣶⣶⡿⠷⠀⠀⠀⣀⣠⣴⡿⠟⠁⠀⠀⠀⠀
⠀⠀⠀⠀⠀⠀⠀⠀⠉⠛⠻⠿⢷⣶⣶⣶⣶⣶⣶⣶⣶⣶⣾⣿⢿⣿⠉⠀⠀⠀⠀⠀⠀⠀
⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⢸⡏⠉⠉⠙⠛⠛⠉⠉⠉⠁⠀⠈⣿⡄⠀⠀⠀⠀⠀⠀⠀
⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⣼⡇⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⣿⡇⠀⠀⠀⠀⠀⠀⠀
⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⣿⠇⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⣿⡇⠀⠀⠀⠀⠀⠀⠀
⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⣿⡇⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⣿⡇⠀⠀⠀⠀⠀⠀⠀
⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⢰⣿⠅⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⣿⣧⠀⠀⠀⠀⠀⠀⠀
⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⢸⣿⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⢸⣿⠀⠀⠀⠀⠀⠀⠀
⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⢸⣿⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⢸⣿⠀⠀⠀⠀⠀⠀⠀
⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⢸⣿⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⢸⣿⠀⠀⠀⠀⠀⠀⠀
⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⢸⡿⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⢸⣿⠀⠀⠀⠀⠀⠀⠀
⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⢹⡇⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⢸⣿⠀⠀⠀⠀⠀⠀⠀
⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⣿⡇⠀⠀⠀⠀⠀⠀⢀⡀⠀⠀⠀⠀⢸⣿⠀⠀⠀⠀⠀⠀⠀
⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⣿⡇⠀⠀⠀⠀⠀⢸⡏⠁⠀⠀⠀⠀⢸⣿⠀⠀⠀⠀⠀⠀⠀
⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⢀⣿⡃⠀⠀⠀⠀⠀⣿⡇⠀⠀⠀⠀⠀⢸⣿⠀⠀⠀⠀⠀⠀⠀
⠀⠀⠀⠀⠀⢀⣴⡾⠟⠻⣾⣿⠀⠀⠀⠀⠀⠀⣿⠁⠀⠀⠀⠀⠀⠀⣿⣤⣤⣄⠀⠀⠀⠀
⠀⠀⠀⠀⢠⣿⠋⠀⠀⠀⠙⠛⠀⠀⠀⠀⠀⢸⣿⠀⠀⠀⠀⠀⠀⠀⠀⠀⠈⢿⣧⠀⠀⠀
⠀⠀⠀⠀⢸⡏⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⢸⣿⠀⠀⠀⠀⠀⠀⠀⠀⠀⢀⣿⡏⠀⠀⠀
⠀⠀⠀⠀⠈⠻⣦⣄⣀⣀⣤⣤⣤⣴⣶⣶⠶⠿⠿⢶⣶⣶⣶⣶⣶⣶⣦⣴⡾⠟⠀⠀⠀⠀
⠀⠀⠀⠀⠀⠀⠈⠉⠉⠉⠉⠉⠉⠉⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀
</pre>
</div>
