//
//  FoodActivityProvider.swift
//  Foodancy
//
//  Created by David Miotti on 05/06/2017.
//  Copyright © 2017 David Miotti. All rights reserved.
//

import UIKit

final class FoodActivityProvider: UIActivityItemProvider {
    var food: Food!
    
    static let oneToOneGoodMessage = "Tu sais que cet aliment est autorisé pendant la grossesse ? 🙂"
    static let oneToOneCareMessage = "Tu sais qu'il faut faire attention à cet aliment pendant la grossesse ? 🙃"
    static let oneToOneAvoidMessage = "Tu sais que cet aliment est dangereux pendant la grossesse ? 🙃"
    
    static let oneToManyGoodMessage = "Savez-vous que cet aliment est autorisé pendant la grossesse ? 🙂"
    static let oneToManyCareMessage = "Savez-vous qu'il faut faire attention à cet aliment pendant la grossesse ? 🙃"
    static let oneToManyAvoidMessage = "Savez-vous que cet aliment est dangereux pendant la grossesse ? 🙃"
    
    override func activityViewController(_ activityViewController: UIActivityViewController, itemForActivityType activityType: UIActivity.ActivityType?) -> Any? {
        guard let type = food?.dangerType else { return nil }

        let isSocial = activityType == .postToFacebook || activityType == .postToTwitter

        let message: String
        if isSocial {
            switch type {
            case .good: message = FoodActivityProvider.oneToManyGoodMessage
            case .avoid: message = FoodActivityProvider.oneToManyAvoidMessage
            case .care: message = FoodActivityProvider.oneToManyCareMessage
            }
        } else {
            switch type {
            case .good: message = FoodActivityProvider.oneToOneGoodMessage
            case .avoid: message = FoodActivityProvider.oneToOneAvoidMessage
            case .care: message = FoodActivityProvider.oneToOneCareMessage
            }
        }

        let status: String
        switch type {
        case .good:     status = "✅ Autorisé"
        case .care:     status = "⚠️ Faire attention"
        case .avoid:    status = "⛔️ Dangereux"
        }

        let foodName = food.name!.firstLetterCapitalization
        return "\(message)\n--\n\(foodName)\n\(status)\nPour voir plus d'aliments 🍉🍭🥑 :"
    }

    override func activityViewController(_ activityViewController: UIActivityViewController, subjectForActivityType activityType: UIActivity.ActivityType?) -> String {
        return "alimentation grossesse"
    }
}
