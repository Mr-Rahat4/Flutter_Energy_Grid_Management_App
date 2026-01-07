import 'package:flutter/material.dart';
import '../auth/auth_service.dart';
import 'login_page.dart';



class SignUpPage extends StatefulWidget {
  const SignUpPage({super.key});

  @override
  State<SignUpPage> createState() => _SignUpPageState();
}

class _SignUpPageState extends State<SignUpPage> {
  @override
  Widget build(BuildContext context) {
    final authService=AuthService();
    final _emailControler = TextEditingController();
    final _passwordControler = TextEditingController();
    final _confirmPasswordControler = TextEditingController();
    void signUp() async {
      final email= _emailControler.text.trim();
      final password=_passwordControler.text.trim();
      final confirmPassword=_confirmPasswordControler.text.trim();
      if(password != confirmPassword){
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Wrong password entered"),
          )
        );
        return;
      }
      try {
        await authService.signUpWithEmailAndPassword(email, password);

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Registration successful"),
            backgroundColor: Colors.green,
          ),
        );

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const LoginPage()),
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    }

    final size=MediaQuery.of(context).size;
    final width=size.width;
    final height=size.height;


    return Scaffold(
      backgroundColor: const Color(0xFFEFFAF7),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: Container(
              width: width*0.9,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: const[
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 20,
                    offset: Offset(0, 10),
                  )

                ]
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    height: 60,
                    width: 60,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Colors.green, Colors.blue],
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(
                      Icons.flash_on,
                      color: Colors.white,
                      size: 32,

                    )
                  ),
                  SizedBox(height: height*0.02,),
                  const Text(
                    "Welcome Back",
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,

                    ),
                  ),
                  SizedBox(height: height*0.02,),
                  const Text(
                    "Sign in to continue",
                    style: TextStyle(

                      color: Colors.grey,
                    ),
                  ),
                  // SizedBox(height: height*0.0375,),
                  // const Align(
                  //   alignment: Alignment.centerLeft,
                  //   child: Text("Full Name"),
                  //
                  // ),
                  // TextField(
                  //
                  //   decoration: InputDecoration(
                  //       hintText: "john doe",
                  //       prefixIcon: const Icon(Icons.person_outline),
                  //       filled: true,
                  //       fillColor: Colors.grey.shade100,
                  //       border: OutlineInputBorder(
                  //         borderRadius: BorderRadius.circular(12),
                  //         borderSide: BorderSide.none,
                  //       )
                  //   ),
                  // ),
                  SizedBox(height: height*0.02,),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text("Email"),
                  ),
                  SizedBox(height: height*0.0375,),
                  TextField(
                    controller: _emailControler,
                    decoration: InputDecoration(
                        hintText: "your@email.com",
                        prefixIcon: const Icon(Icons.email_outlined),
                        filled: true,
                        fillColor: Colors.grey.shade100,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        )

                    ),
                  ),
                  SizedBox(height: height*0.02,),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text("Password"),
                  ),
                  SizedBox(height: height*0.0375,),
                  TextField(
                    controller: _passwordControler,
                    obscureText: true,
                    decoration: InputDecoration(
                        hintText: "Enter your password",
                        prefixIcon: const Icon(Icons.lock_outline),
                        filled: true,
                        fillColor: Colors.grey.shade100,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        )
                    ),
                  ),
                  SizedBox(height: height*0.02,),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text("Confirm Password"),
                  ),
                  SizedBox(height: height*0.0375,),
                  TextField(
                    controller: _confirmPasswordControler,
                    obscureText: true,
                    decoration: InputDecoration(
                        hintText: "Enter your confirm password",
                        prefixIcon: const Icon(Icons.lock_outline),
                        filled: true,
                        fillColor: Colors.grey.shade100,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        )
                    ),
                  ),
                  SizedBox(height: height*0.03,),
                  Container(
                    width: double.infinity,
                    height: height*0.075,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Colors.green,Colors.blue],
                      ),
                      borderRadius: BorderRadius.circular(14),

                    ),
                    child: ElevatedButton(
                      onPressed: (){
                        signUp();
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context)=> LoginPage(),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        "Sign Up",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                    ),

                  ),
                  SizedBox(height: height*0.02,),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text("Already have an account? "),
                      GestureDetector(
                        onTap: (){

                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context)=> LoginPage(),
                            ),
                          );
                        },
                        child: Text("Sign In",
                          style: TextStyle(
                            color: Colors.blue,
                            fontWeight: FontWeight.bold,
                          ),
                        ),


                      )
                    ]
                  )


                ]
              ),


            ),
          ),
        ),
      ),
    );
  }
}
