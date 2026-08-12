Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check

  root "automation_runs#index"
  resources :automation_runs, only: %i[index show]

  resource :session, only: %i[new create destroy]
  resources :users, only: %i[new create]

  namespace :settings do
    resource :github_connection, only: %i[show destroy] do
      get :authorize
      get :callback
    end

    resource :clickup_connection, only: %i[show destroy] do
      get :authorize
      get :callback
    end

    resource :automation_config, only: %i[show] do
      get :edit_repo
      patch :update_repo
      get :edit_branch
      patch :update_branch
      get :edit_workspace
      patch :update_workspace
      get :edit_space
      patch :update_space
      get :edit_project
      patch :update_project
      get :edit_list
      patch :update_list
      get :edit_statuses
      patch :update_statuses
      patch :toggle_enabled
    end
  end
end
