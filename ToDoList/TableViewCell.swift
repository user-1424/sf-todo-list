//
//  TableViewCell.swift
//  ToDoList
//
//  Created by Сергей Яковлев on 22.09.2025.
//

import UIKit

protocol TableViewCellDelegate: AnyObject {
    
    func tableViewCellDidTapCheckmark(_ tableViewCell: TableViewCell)

    func tableViewCellDidStartEditingTextView(_ tableViewCell: TableViewCell)
    
    func tableViewCellDidStopEditingTextView(_ tableViewCell: TableViewCell)

    func tableViewCellDidEditTextView(_ tableViewCell: TableViewCell)
    
    func tableViewCellDidTapEnterKey(_ tableViewCell: TableViewCell)
    
}

class TableViewCell: UITableViewCell {
    
    let checkmarkButton = UIButton()
    
    private var _checked: Bool = false
    var isChecked: Bool {
        get { _checked }
        set {
            _checked = newValue
            checkmarkButton.setImage(_checked ? UIImage(systemName: "checkmark.circle") : UIImage(systemName: "circle"), for: .normal)
        }
    }
    
    let textView = UITextView()
    
    private var _text: String = ""
    var text: String {
        get { _text }
        set {
            _text = newValue
            showsPlaceholder = (_text == "")
        }
    }
    
    var _placeholderText: String = ""
    var placeholderText: String {
        get { _placeholderText }
        set {
            _placeholderText = newValue
            if _showsPlaceholder {
                textView.text = _placeholderText
            }
        }
    }
    
    private var _showsPlaceholder: Bool = true
    private var showsPlaceholder: Bool {
        get { _showsPlaceholder }
        set {
            _showsPlaceholder = newValue
            if _showsPlaceholder {
                checkmarkButton.isHidden = true
                textView.textColor = UIColor.black.withAlphaComponent(0.25)
                textView.text = _placeholderText
            } else {
                checkmarkButton.isHidden = false
                textView.textColor = .accent
                textView.text = _text
            }
        }
    }
    
    weak var delegate: TableViewCellDelegate?
    
    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        setupViews()
    }
    
    required init?(coder: NSCoder) {
        fatalError()
    }
    
    private func rootViewController() -> UIViewController? {
        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let window = windowScene.windows.first
        else { return nil }
        return window.rootViewController
    }
    
    private func setupViews() {
        contentView.addSubview(checkmarkButton)
        contentView.addSubview(textView)
        
        backgroundColor = rootViewController()?.view.backgroundColor  /// Необходимо, чтобы при перетаскивании ячейки сохранялся цвет фона (в противном случае устанавливается белый цвет — по-видимому, баг в UIKit).
        
        checkmarkButton.setPreferredSymbolConfiguration(UIImage.SymbolConfiguration(pointSize: 40), forImageIn: .normal)
        isChecked = false   /// Устанавливает checkmarkButton.image.
        checkmarkButton.addTarget(self, action: #selector(checkmarkButtonTapped), for: .touchUpInside)
        
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.lineSpacing = -5
        textView.typingAttributes = [NSAttributedString.Key.paragraphStyle: paragraphStyle]
        textView.font = .init(name: "Chalkboard SE", size: 25)
        textView.backgroundColor = .clear
        textView.isScrollEnabled = false
        textView.delegate = self
        
        checkmarkButton.translatesAutoresizingMaskIntoConstraints = false
        textView.translatesAutoresizingMaskIntoConstraints = false

        NSLayoutConstraint.activate([
            checkmarkButton.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 20),
            checkmarkButton.widthAnchor.constraint(equalToConstant: 40),
            checkmarkButton.firstBaselineAnchor.constraint(equalTo: textView.firstBaselineAnchor, constant: 4),
            checkmarkButton.heightAnchor.constraint(equalToConstant: 40),
            
            textView.leadingAnchor.constraint(equalTo: checkmarkButton.trailingAnchor, constant: 5),
            textView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -40),  /// 40 пунктов справа зарезервировано, чтобы всегда можно было выйти из режима редактирования, тапнув правый край экрана.
            textView.topAnchor.constraint(equalTo: contentView.topAnchor, constant: -3),
            textView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -3),
            
            contentView.heightAnchor.constraint(greaterThanOrEqualToConstant: 52)  /// Пустой UITextField имеет уменьшенный intrinsic size (на мой взгляд, это баг), поэтому устанавливаем обычную высоту строки в качестве минимальной.
        ])
    }
    
    @objc func checkmarkButtonTapped() {
        delegate?.tableViewCellDidTapCheckmark(self)
    }
    
}

extension TableViewCell: UITextViewDelegate {
    
    func textViewDidBeginEditing(_ textView: UITextView) {
        if showsPlaceholder {
            showsPlaceholder = false
        }
        delegate?.tableViewCellDidStartEditingTextView(self)
    }
    
    func textViewDidEndEditing(_ textView: UITextView) {
        if text == "" {
            isChecked = false
            showsPlaceholder = true
        }
        delegate?.tableViewCellDidStopEditingTextView(self)
    }
    
    func textView(_ textView: UITextView, shouldChangeTextIn range: NSRange, replacementText text: String) -> Bool {
        if text == "\n" {
            delegate?.tableViewCellDidTapEnterKey(self)
            return false
        }
        return true
    }
    
    func textViewDidChange(_ textView: UITextView) {
        _text = textView.text
        delegate?.tableViewCellDidEditTextView(self)
    }
        
}
