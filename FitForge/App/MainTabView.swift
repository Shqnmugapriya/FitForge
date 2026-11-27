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
    @StateObject private var settingsViewModel = SettingsViewModel()

    @State private var selectedTab: Tab = .dashboard
    @State private var showingAddWorkout = false

    var body: some View {
        TabView(selection: $selectedTab) {
            DashboardView(
                settingsViewModel: settingsViewModel,
                authViewModel: authViewModel,
                onAddWorkout: { showingAddWorkout = true },
                onViewAllWorkouts: { selectedTab = .workouts }
            )
            .tabItem {
                Label("Dashboard", systemImage: "rectangle.grid.2x2.fill")
            }
            .tag(Tab.dashboard)

            WorkoutListView(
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
                onViewWorkouts: { selectedTab = .workouts }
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
        .tint(Theme.metallicGold)
        .sheet(isPresented: $showingAddWorkout) {
            WorkoutFormView(
                viewModel: WorkoutFormViewModel(
                    repository: WorkoutRepository(modelContext: modelContext)
                )
            )
        }
    }
}
