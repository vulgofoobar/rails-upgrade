class ProjectsController < ApplicationController
  before_filter :find_project, :only => [:show, :edit, :update, :destroy]
  cache_sweeper :summary_sweeper, :only => [:create, :update, :destroy]

  def index
    @projects = Project.alphabetical.includes(:work_sessions)
  end

  def show
    @sessions = @project.pomodoro_sessions.newest_first
  end

  def new
    @project = Project.new
  end

  def edit
  end

  def create
    @project = Project.new(params[:project])
    if @project.save
      redirect_to projects_path, :notice => "Tag created."
    else
      render :new
    end
  end

  def update
    if @project.update_attributes(params[:project])
      redirect_to projects_path, :notice => "Tag updated."
    else
      render :edit
    end
  end

  def destroy
    @project.destroy
    redirect_to projects_path, :notice => "Tag removed."
  end

  private

  def find_project
    @project = Project.find(params[:id])
  end
end
