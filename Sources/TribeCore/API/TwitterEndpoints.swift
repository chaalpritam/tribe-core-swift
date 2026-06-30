import Foundation

/// Twitter-shaped read endpoints not needed by tribe-insta: channels,
/// polls, events, tasks, crowdfunds, tips, karma, activity, and DM
/// groups. Shared feed/user/search/DM 1:1 reads live in `Endpoints.swift`.
public extension HubClient {
    // MARK: - Channels

    func fetchChannels() async throws -> [Channel] {
        let res: ChannelListResponse = try await get("v1/channels")
        return res.channels
    }

    func fetchJoinedChannels(_ tid: String) async throws -> [Channel] {
        let res: ChannelListResponse = try await get("v1/users/\(tid)/channels")
        return res.channels
    }

    // MARK: - Polls

    func fetchPolls() async throws -> [Poll] {
        let res: PollListResponse = try await get("v1/polls")
        return res.polls
    }

    func fetchPoll(_ id: String) async throws -> PollDetailResponse {
        try await get("v1/polls/\(id)")
    }

    // MARK: - Events

    func fetchEvents(upcomingOnly: Bool = true) async throws -> [Event] {
        let q = upcomingOnly ? ["upcoming": "true"] : [:]
        let res: EventListResponse = try await get("v1/events", query: q)
        return res.events
    }

    // MARK: - Tasks

    func fetchTasks(status: String? = nil) async throws -> [TaskItem] {
        let q = status.map { ["status": $0] } ?? [:]
        let res: TaskListResponse = try await get("v1/tasks", query: q)
        return res.tasks
    }

    // MARK: - Crowdfunds

    func fetchCrowdfunds() async throws -> [Crowdfund] {
        let res: CrowdfundListResponse = try await get("v1/crowdfunds")
        return res.crowdfunds
    }

    // MARK: - Tips

    func fetchTipsSent(_ tid: String, limit: Int = 50) async throws -> [Tip] {
        let res: TipListResponse = try await get(
            "v1/tips/sent/\(tid)",
            query: ["limit": String(limit)]
        )
        return res.tips
    }

    func fetchTipsReceived(_ tid: String, limit: Int = 50) async throws -> [Tip] {
        let res: TipListResponse = try await get(
            "v1/tips/received/\(tid)",
            query: ["limit": String(limit)]
        )
        return res.tips
    }

    /// On-chain tips a TID has sent (mirrored from tip-registry PDAs).
    func fetchOnchainTipsSent(_ tid: String, limit: Int = 50) async throws -> [OnchainTip] {
        let res: OnchainTipListResponse = try await get(
            "v1/tips/onchain/sent/\(tid)",
            query: ["limit": String(limit)]
        )
        return res.tips
    }

    /// On-chain tips a TID has received.
    func fetchOnchainTipsReceived(_ tid: String, limit: Int = 50) async throws -> [OnchainTip] {
        let res: OnchainTipListResponse = try await get(
            "v1/tips/onchain/received/\(tid)",
            query: ["limit": String(limit)]
        )
        return res.tips
    }

    /// Aggregate on-chain tip stats for a single target hash.
    func fetchOnchainTipStats(forTarget hash: String) async throws -> OnchainTipStats {
        let escaped = hash.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? hash
        return try await get("v1/tips/onchain/target/\(escaped)", query: ["limit": "1"])
    }

    // MARK: - Karma

    func fetchKarma(_ tid: String) async throws -> KarmaSummary? {
        try? await get("v1/users/\(tid)/karma")
    }

    // MARK: - Activity

    /// Per-account activity log: every signed envelope plus every
    /// follow / unfollow op the ER has touched for this TID.
    func fetchActivity(_ tid: String, limit: Int = 200) async throws -> [ActivityRow] {
        struct R: Decodable { let activity: [ActivityRow] }
        let r: R = try await get(
            "v1/users/\(tid)/activity",
            query: ["limit": String(limit)]
        )
        return r.activity
    }

    // MARK: - Search (twitter-only surfaces)

    func searchChannels(_ query: String) async throws -> [Channel] {
        let res: ChannelListResponse = try await get("v1/search/channels", query: ["q": query, "limit": "20"])
        return res.channels
    }

    func searchPolls(_ query: String) async throws -> [Poll] {
        let res: PollListResponse = try await get("v1/search/polls", query: ["q": query, "limit": "20"])
        return res.polls
    }

    func searchEvents(_ query: String) async throws -> [Event] {
        let res: EventListResponse = try await get("v1/search/events", query: ["q": query, "limit": "20"])
        return res.events
    }

    func searchTasks(_ query: String) async throws -> [TaskItem] {
        let res: TaskListResponse = try await get("v1/search/tasks", query: ["q": query, "limit": "20"])
        return res.tasks
    }

    func searchCrowdfunds(_ query: String) async throws -> [Crowdfund] {
        let res: CrowdfundListResponse = try await get("v1/search/crowdfunds", query: ["q": query, "limit": "20"])
        return res.crowdfunds
    }

    // MARK: - DM groups

    func fetchGroups(_ tid: String) async throws -> [DMGroup] {
        struct R: Decodable { let groups: [DMGroup] }
        let r: R = try await get("v1/dm/groups/member/\(tid)")
        return r.groups
    }

    func fetchGroup(_ groupId: String) async throws -> DMGroupDetails {
        try await get("v1/dm/groups/\(groupId)")
    }

    func fetchGroupMessages(groupId: String, tid: String) async throws -> [DMMessage] {
        struct R: Decodable { let messages: [DMMessage] }
        let r: R = try await get(
            "v1/dm/groups/\(groupId)/messages",
            query: ["tid": tid]
        )
        return r.messages
    }
}
