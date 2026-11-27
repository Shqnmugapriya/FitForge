import SwiftData
import SwiftUI

/// Primary 4-tab navigation container for authenticated FitForge sessions.
struct MainTabView: View {
    enum Tab: Hashable {
        case dashboard
        case workouts
        case progress
        case settings
    }

    @Environment(\.modelContext) private var modelContext
    @ObservedObject var authViewModel: AuthViewModel
    @ObservedObject var settingsViewModel: SettingsViewModel
    @StateObject private var workoutListViewModel = WorkoutListViewModel()

    @State private var selectedTab: Tab = .dashboard
    @State private var showingAddWorkout = false

    var body: some View {
        TabView(selection: $selectedTab) {
            DashboardView(
                settingsViewModel: settingsViewModel,
                onViewAllWorkouts: {
                    workoutListViewModel.clearFilters()
                    selectedTab = .workouts
                },
                onViewPlannedWorkouts: {
                    workoutListViewModel.clearFilters()
                    workoutListViewModel.selectedStatus = .planned
                    selectedTab = .workouts
                }
            )
            .tabItem {
                Label("Dashboard", systemImage: "rectangle.grid.2x2.fill")
            }
            .tag(Tab.dashboard)

            WorkoutListView(
                viewModel: workoutListViewModel,
                settingsViewModel: settingsViewModel,
                onAddWorkout: { showingAddWorkout = true }
            )
            .tabItem {
                Label("Workouts", systemImage: "dumbbell.fill")
            }
            .tag(Tab.workouts)

            FitForgeProgressView(
                settingsViewModel: settingsViewModel,
                onAddWorkout: { showingAddWorkout = true },
                onViewPlannedWorkouts: {
                    workoutListViewModel.clearFilters()
                    workoutListViewModel.selectedStatus = .planned
                    selectedTab = .workouts
                }
            )
            .tabItem {
                Label("Progress", systemImage: "chart.line.uptrend.xyaxis")
            }
            .tag(Tab.progress)

            SettingsView(
                settingsViewModel: settingsViewModel,
                authViewModel: authViewModel
            )
            .tabItem {
                Label("Settings", systemImage: "gearshape.fill")
            }
            .tag(Tab.settings)
        }
        .tint(Theme.interactiveText)
        .sheet(isPresented: $showingAddWorkout) {
            WorkoutFormView(
                viewModel: WorkoutFormViewModel(
                    repository: WorkoutRepository(modelContext: modelContext)
                )
            )
            .preferredColorScheme(settingsViewModel.appearance.preferredColorScheme)
        }
    }
}
