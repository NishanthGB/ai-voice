//
//  ContactUs.swift
//  AN-Voice Note Tracker App
//
//  Created by Aditya Kumar Choubisa on 16/10/25.
//

import SwiftUI

struct ContactUs: View {
    @Environment(\.dismiss) var dismiss
    @State var contactViewModel = SettingView.ContactUsViewModel()
    var body: some View {
        NavigationStack{
            VStack(alignment: .leading,spacing:50){
                VStack(alignment: .leading,spacing:15){
                    HStack{
                        Button{
                            dismiss()
                        }label: {
                            Image(systemName: "multiply")
                                .foregroundStyle(.gray)
                                .font(.title3)
                                .padding(10)
                                .glassIfAvailable()

                        }
                        Spacer()
                        Button{
                            Task {
                               await contactViewModel.ContactUs()
                            }

                        }label: {

                            Image(systemName: "arrow.up")
                                                .foregroundColor(.gray)
                                                .font(.title3)
                                                .padding(10)
                                                .glassIfAvailable()
                                                
                                
                        }
                    }
                   Text("New Age AN App Report")
                       .font(.title)
                       .fontWeight(.bold)
                }
                .padding(.trailing)
                VStack(alignment: .leading){
                    HStack{
                        Text("To:")
                            .foregroundStyle(.gray)
                        TextField("",text: $contactViewModel.email)
                            .font(.callout)
                            .foregroundStyle(.blue)
                            .fontWeight(.semibold)
                    }
                   
                    Divider()
                    HStack{
                        Text("CC/BCC,From:")
                            .foregroundStyle(.gray)
                        TextField("",text: $contactViewModel.carbonCopy)
                            .font(.callout)
                            .foregroundStyle(.gray)
                            .fontWeight(.semibold)
                    }
                    Divider()
                    HStack{
                        Text("Subject:")
                            .foregroundStyle(.gray)
                        TextField("",text: $contactViewModel.subject)
                            .font(.callout)
                            .foregroundStyle(.gray)
                            .fontWeight(.semibold)
                           
                    }
                    Divider()
                     VStack(alignment: .leading){
                         Text("Please Describe your problem:")
                         TextEditor(text: $contactViewModel.description)
                             .frame(height:100)
                     }
                }
               Spacer()
               
                
            }
            .padding(.leading)
            .padding(.top)
            .alert("\(contactViewModel.responseMessage)",isPresented: $contactViewModel.showAlert){
                Button("Ok"){
                    withAnimation{
                        contactViewModel.showAlert = false
                    }
                }
            }
           
        }
    }
}

#Preview {
    ContactUs()
}
