import Foundation

/// Twitter-shaped write endpoints not needed by tribe-insta: polls,
/// events, tasks, crowdfunds, tips, DM groups, and channel
/// create/join/leave. Shared publish/reaction/DM 1:1 writes live in
/// `Publish.swift`.
public extension HubClient {
    @discardableResult
    func voteOnPoll(
        pollId: String,
        optionIndex: Int,
        as appKey: AppKey,
        tid: String
    ) async throws -> String {
        let envelope = try MessageSigner.sign(
            type: MessageType.pollVote.rawValue,
            tid: tid,
            body: ["poll_id": pollId, "option_index": optionIndex],
            appKey: appKey
        )
        return try await submit(envelope: envelope)
    }

    @discardableResult
    func rsvp(
        eventId: String,
        status: String, // "yes" | "no" | "maybe"
        as appKey: AppKey,
        tid: String
    ) async throws -> String {
        let envelope = try MessageSigner.sign(
            type: MessageType.eventRSVP.rawValue,
            tid: tid,
            body: ["event_id": eventId, "status": status],
            appKey: appKey
        )
        return try await submit(envelope: envelope)
    }

    @discardableResult
    func claimTask(
        taskId: String,
        as appKey: AppKey,
        tid: String
    ) async throws -> String {
        let envelope = try MessageSigner.sign(
            type: MessageType.taskClaim.rawValue,
            tid: tid,
            body: ["task_id": taskId],
            appKey: appKey
        )
        return try await submit(envelope: envelope)
    }

    @discardableResult
    func completeTask(
        taskId: String,
        as appKey: AppKey,
        tid: String
    ) async throws -> String {
        let envelope = try MessageSigner.sign(
            type: MessageType.taskComplete.rawValue,
            tid: tid,
            body: ["task_id": taskId],
            appKey: appKey
        )
        return try await submit(envelope: envelope)
    }

    @discardableResult
    func pledgeCrowdfund(
        crowdfundId: String,
        amount: Decimal,
        currency: String,
        as appKey: AppKey,
        tid: String
    ) async throws -> String {
        let envelope = try MessageSigner.sign(
            type: MessageType.crowdfundPledge.rawValue,
            tid: tid,
            body: [
                "crowdfund_id": crowdfundId,
                "amount": NSDecimalNumber(decimal: amount).doubleValue,
                "currency": currency,
            ],
            appKey: appKey
        )
        return try await submit(envelope: envelope)
    }

    /// Publish a TIP_ADD envelope (off-chain receipt).
    @discardableResult
    func publishTip(
        recipientTid: String,
        amount: Decimal,
        currency: String,
        targetHash: String? = nil,
        txSignature: String? = nil,
        as appKey: AppKey,
        tid: String
    ) async throws -> String {
        var body: [String: Any] = [
            "recipient_tid": recipientTid.numericIfFits(),
            "amount": NSDecimalNumber(decimal: amount).doubleValue,
            "currency": currency,
        ]
        if let targetHash { body["target_hash"] = targetHash }
        if let txSignature { body["tx_signature"] = txSignature }
        let envelope = try MessageSigner.sign(
            type: MessageType.tipAdd.rawValue,
            tid: tid,
            body: body,
            appKey: appKey
        )
        return try await submit(envelope: envelope)
    }

    // MARK: - DM groups

    @discardableResult
    func createGroup(
        groupId: String,
        name: String,
        memberTIDs: [String],
        as appKey: AppKey,
        tid: String
    ) async throws -> Data {
        let body: [String: Any] = [
            "group_id": groupId,
            "name": name,
            "member_tids": memberTIDs.map { $0.numericIfFitsInt() },
        ]
        let envelope = try MessageSigner.sign(
            type: MessageType.dmGroupCreate.rawValue,
            tid: tid,
            body: body,
            appKey: appKey
        )
        return try await postRaw(path: "v1/dm/groups/create", envelope: envelope)
    }

    @discardableResult
    func sendGroupMessage(
        groupId: String,
        ciphertexts: [(recipientTid: String, ciphertext: Data, nonce: Data)],
        senderX25519: Data,
        as appKey: AppKey,
        tid: String
    ) async throws -> Data {
        let entries: [[String: Any]] = ciphertexts.map { c in
            [
                "recipient_tid": c.recipientTid.numericIfFitsInt(),
                "ciphertext": c.ciphertext.base64EncodedString(),
                "nonce": c.nonce.base64EncodedString(),
            ]
        }
        let body: [String: Any] = [
            "group_id": groupId,
            "sender_x25519": senderX25519.base64EncodedString(),
            "ciphertexts": entries,
        ]
        let envelope = try MessageSigner.sign(
            type: MessageType.dmGroupSend.rawValue,
            tid: tid,
            body: body,
            appKey: appKey
        )
        return try await postRaw(path: "v1/dm/groups/send", envelope: envelope)
    }

    @discardableResult
    func leaveGroup(
        groupId: String,
        as appKey: AppKey,
        tid: String
    ) async throws -> Data {
        let envelope = try MessageSigner.sign(
            type: MessageType.dmGroupLeave.rawValue,
            tid: tid,
            body: ["group_id": groupId],
            appKey: appKey
        )
        return try await postRaw(path: "v1/dm/groups/leave", envelope: envelope)
    }

    @discardableResult
    func addGroupMember(
        groupId: String,
        memberTID: String,
        as appKey: AppKey,
        tid: String
    ) async throws -> Data {
        let envelope = try MessageSigner.sign(
            type: MessageType.dmGroupAddMember.rawValue,
            tid: tid,
            body: [
                "group_id": groupId,
                "tid": memberTID.numericIfFitsInt(),
            ],
            appKey: appKey
        )
        return try await postRaw(path: "v1/dm/groups/add-member", envelope: envelope)
    }

    @discardableResult
    func deleteGroup(
        groupId: String,
        as appKey: AppKey,
        tid: String
    ) async throws -> Data {
        let envelope = try MessageSigner.sign(
            type: MessageType.dmGroupDelete.rawValue,
            tid: tid,
            body: ["group_id": groupId],
            appKey: appKey
        )
        return try await postRaw(path: "v1/dm/groups/delete", envelope: envelope)
    }

    @discardableResult
    func removeGroupMember(
        groupId: String,
        memberTID: String,
        as appKey: AppKey,
        tid: String
    ) async throws -> Data {
        let envelope = try MessageSigner.sign(
            type: MessageType.dmGroupRemoveMember.rawValue,
            tid: tid,
            body: [
                "group_id": groupId,
                "tid": memberTID.numericIfFitsInt(),
            ],
            appKey: appKey
        )
        return try await postRaw(path: "v1/dm/groups/remove-member", envelope: envelope)
    }

    @discardableResult
    func markDMRead(
        conversationId: String,
        lastReadHash: String,
        as appKey: AppKey,
        tid: String
    ) async throws -> Data {
        let envelope = try MessageSigner.sign(
            type: MessageType.dmRead.rawValue,
            tid: tid,
            body: [
                "conversation_id": conversationId,
                "last_read_hash": lastReadHash,
            ],
            appKey: appKey
        )
        return try await postRaw(path: "v1/dm/read", envelope: envelope)
    }

    // MARK: - Channel / poll / event / task / crowdfund creation

    @discardableResult
    func createChannel(
        channelId: String,
        name: String,
        description: String?,
        kind: Int,
        latitude: Double? = nil,
        longitude: Double? = nil,
        as appKey: AppKey,
        tid: String
    ) async throws -> String {
        var body: [String: Any] = [
            "channel_id": channelId,
            "name": name,
            "kind": kind,
        ]
        if let description, !description.isEmpty { body["description"] = description }
        if kind == 2 {
            if let latitude { body["latitude"] = latitude }
            if let longitude { body["longitude"] = longitude }
        }
        let envelope = try MessageSigner.sign(
            type: MessageType.channelAdd.rawValue,
            tid: tid,
            body: body,
            appKey: appKey
        )
        return try await submit(envelope: envelope)
    }

    @discardableResult
    func joinChannel(_ channelId: String, as appKey: AppKey, tid: String) async throws -> String {
        let envelope = try MessageSigner.sign(
            type: MessageType.channelJoin.rawValue,
            tid: tid,
            body: ["channel_id": channelId],
            appKey: appKey
        )
        return try await submit(envelope: envelope)
    }

    @discardableResult
    func leaveChannel(_ channelId: String, as appKey: AppKey, tid: String) async throws -> String {
        let envelope = try MessageSigner.sign(
            type: MessageType.channelLeave.rawValue,
            tid: tid,
            body: ["channel_id": channelId],
            appKey: appKey
        )
        return try await submit(envelope: envelope)
    }

    @discardableResult
    func createPoll(
        pollId: String,
        question: String,
        options: [String],
        expiresAt: Date?,
        channelId: String?,
        as appKey: AppKey,
        tid: String
    ) async throws -> String {
        var body: [String: Any] = [
            "poll_id": pollId,
            "question": question,
            "options": options,
        ]
        if let expiresAt { body["expires_at"] = Int(expiresAt.timeIntervalSince1970) }
        if let channelId, !channelId.isEmpty { body["channel_id"] = channelId }
        let envelope = try MessageSigner.sign(
            type: MessageType.pollAdd.rawValue,
            tid: tid,
            body: body,
            appKey: appKey
        )
        return try await submit(envelope: envelope)
    }

    @discardableResult
    func createEvent(
        eventId: String,
        title: String,
        description: String?,
        startsAt: Date,
        endsAt: Date?,
        locationText: String?,
        latitude: Double? = nil,
        longitude: Double? = nil,
        channelId: String?,
        imageURL: String?,
        as appKey: AppKey,
        tid: String
    ) async throws -> String {
        var body: [String: Any] = [
            "event_id": eventId,
            "title": title,
            "starts_at": Int(startsAt.timeIntervalSince1970),
        ]
        if let description, !description.isEmpty { body["description"] = description }
        if let endsAt { body["ends_at"] = Int(endsAt.timeIntervalSince1970) }
        if let locationText, !locationText.isEmpty { body["location_text"] = locationText }
        if let latitude { body["latitude"] = latitude }
        if let longitude { body["longitude"] = longitude }
        if let channelId, !channelId.isEmpty { body["channel_id"] = channelId }
        if let imageURL, !imageURL.isEmpty { body["image_url"] = imageURL }
        let envelope = try MessageSigner.sign(
            type: MessageType.eventAdd.rawValue,
            tid: tid,
            body: body,
            appKey: appKey
        )
        return try await submit(envelope: envelope)
    }

    @discardableResult
    func createTask(
        taskId: String,
        title: String,
        description: String?,
        rewardText: String?,
        channelId: String?,
        as appKey: AppKey,
        tid: String
    ) async throws -> String {
        var body: [String: Any] = [
            "task_id": taskId,
            "title": title,
        ]
        if let description, !description.isEmpty { body["description"] = description }
        if let rewardText, !rewardText.isEmpty { body["reward_text"] = rewardText }
        if let channelId, !channelId.isEmpty { body["channel_id"] = channelId }
        let envelope = try MessageSigner.sign(
            type: MessageType.taskAdd.rawValue,
            tid: tid,
            body: body,
            appKey: appKey
        )
        return try await submit(envelope: envelope)
    }

    @discardableResult
    func createCrowdfund(
        crowdfundId: String,
        title: String,
        description: String?,
        goalAmount: Double,
        currency: String?,
        deadline: Date?,
        imageURL: String?,
        channelId: String?,
        as appKey: AppKey,
        tid: String
    ) async throws -> String {
        var body: [String: Any] = [
            "crowdfund_id": crowdfundId,
            "title": title,
            "goal_amount": goalAmount,
        ]
        if let description, !description.isEmpty { body["description"] = description }
        if let currency, !currency.isEmpty { body["currency"] = currency }
        if let deadline { body["deadline_at"] = Int(deadline.timeIntervalSince1970) }
        if let imageURL, !imageURL.isEmpty { body["image_url"] = imageURL }
        if let channelId, !channelId.isEmpty { body["channel_id"] = channelId }
        let envelope = try MessageSigner.sign(
            type: MessageType.crowdfundAdd.rawValue,
            tid: tid,
            body: body,
            appKey: appKey
        )
        return try await submit(envelope: envelope)
    }
}

private extension String {
    func numericIfFits() -> Any {
        if let n = Int64(self), abs(n) < 9_007_199_254_740_992 {
            return n
        }
        return self
    }

    func numericIfFitsInt() -> Any { numericIfFits() }
}
