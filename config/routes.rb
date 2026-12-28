Pomodoro::Application.routes.draw do
  root :to => "timer#show"

  resources :projects, :path => "tags"
  resources :pomodoro_sessions, :only => [:index, :create]
  resource :settings, :only => [:show, :update]

  match "/summary" => "summaries#show", :as => :summary

  namespace :api do
    resources :pomodoro_sessions, :only => [:index, :show, :create]
  end
end
